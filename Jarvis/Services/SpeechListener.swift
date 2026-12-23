//
//  SpeechListener.swift
//  Jarvis
//
//  Keeps the microphone open, turns speech into finished utterances
//  and reports the microphone level for the orb.
//

import AVFoundation
import Foundation
import Network
import Speech

/// Carries audio buffers from the audio thread to the current recognition request.
private final class AudioRequestBox {
    private let lock = NSLock()
    private var request: SFSpeechAudioBufferRecognitionRequest?

    func set(_ request: SFSpeechAudioBufferRecognitionRequest?) {
        lock.lock()
        self.request = request
        lock.unlock()
    }

    func append(_ buffer: AVAudioPCMBuffer) {
        lock.lock()
        request?.append(buffer)
        lock.unlock()
    }
}

@MainActor
@Observable
final class SpeechListener {

    // MARK: - State

    var isListening = false
    var isStarting = false
    var level: Double = 0
    var permissionDenied = false
    var errorMessage: String?

    /// Called with every finished utterance, on the main actor.
    var onUtterance: ((String) -> Void)?

    // MARK: - Speech

    // Язык распознавания берётся из настроек: русский или английский.
    private var recognizer: SFSpeechRecognizer?
    private var recognizerLocaleIdentifier = ""
    private let audioEngine = AVAudioEngine()

    // Сеть: пока она есть — распознаём на сервере, без неё — на устройстве.
    private let pathMonitor = NWPathMonitor()
    private let pathQueue = DispatchQueue(label: "adam.speech.network")
    private var monitorStarted = false
    private var isOnline = true
    private let requestBox = AudioRequestBox()
    private var task: SFSpeechRecognitionTask?
    private var buffer = ""
    private var lastResultAt = Date.distantPast
    private var silenceTimer: Timer?
    private var isRestarting = false
    private var restartDelay: Double = 0.3
    private var tapInstalled = false

    // MARK: - Start / Stop

    func start() async {
        guard !isListening, !isStarting else { return }
        isStarting = true
        permissionDenied = false
        errorMessage = nil
        defer { isStarting = false }

        guard await Self.requestSpeechAuthorization() else {
            permissionDenied = true
            errorMessage = "Нет доступа к распознаванию речи. Включите его в Настройках."
            return
        }
        guard await Self.requestMicrophoneAccess() else {
            permissionDenied = true
            errorMessage = "Нет доступа к микрофону. Включите его в Настройках."
            return
        }
        guard let recognizer = activeRecognizer(),
              recognizer.isAvailable || recognizer.supportsOnDeviceRecognition else {
            errorMessage = "Распознавание речи сейчас недоступно. Проверьте интернет и попробуйте ещё раз."
            return
        }

        startNetworkMonitor()

        do {
            try configureSession()
            try startEngine()
            try beginTask()
            isListening = true
            restartDelay = 0.3
            startSilenceTimer()
        } catch {
            errorMessage = "Не удалось включить микрофон: \(error.localizedDescription)"
            stop()
        }
    }

    func stop() {
        silenceTimer?.invalidate()
        silenceTimer = nil
        cancelTask()
        requestBox.set(nil)
        if audioEngine.isRunning {
            audioEngine.stop()
        }
        if tapInstalled {
            audioEngine.inputNode.removeTap(onBus: 0)
            tapInstalled = false
        }
        isListening = false
        isRestarting = false
        level = 0
        buffer = ""
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    // MARK: - Engine and tap

    private func configureSession() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetooth, .duckOthers])
        try session.setActive(true, options: .notifyOthersOnDeactivation)
    }

    /// The engine and the tap stay in place while listening; only the
    /// recognition task is replaced, so the microphone never drops out.
    private func startEngine() throws {
        let input = audioEngine.inputNode
        let format = input.outputFormat(forBus: 0)

        if !tapInstalled {
            input.removeTap(onBus: 0)
            let box = requestBox
            var counter = 0
            var lastSent: Double = -1
            input.installTap(onBus: 0, bufferSize: 2048, format: format) { [weak self] buffer, _ in
                box.append(buffer)

                // Уровень для шара обновляется редко и только когда он правда меняется,
                // чтобы экран не перерисовывался на каждый буфер.
                counter += 1
                guard counter % 3 == 0 else { return }
                let current = Self.level(of: buffer)
                guard abs(current - lastSent) > 0.05 else { return }
                lastSent = current
                Task { @MainActor [weak self] in
                    self?.level = current
                }
            }
            tapInstalled = true
        }

        if !audioEngine.isRunning {
            audioEngine.prepare()
            try audioEngine.start()
        }
    }

    // MARK: - Network

    private func startNetworkMonitor() {
        guard !monitorStarted else { return }
        monitorStarted = true
        pathMonitor.pathUpdateHandler = { [weak self] path in
            let online = path.status == .satisfied
            Task { @MainActor [weak self] in
                self?.networkChanged(online: online)
            }
        }
        pathMonitor.start(queue: pathQueue)
    }

    /// Связь пропала или вернулась — перезапускаем распознавание
    /// в нужном режиме: на устройстве или на сервере.
    private func networkChanged(online: Bool) {
        let wasOnline = isOnline
        isOnline = online
        if wasOnline != online, isListening, !isRestarting {
            scheduleRestart(after: 0.1)
        }
    }

    // MARK: - Recognition language

    private func activeRecognizer() -> SFSpeechRecognizer? {
        let identifier = Talk.recognizerLocaleIdentifier
        if recognizer == nil || recognizerLocaleIdentifier != identifier {
            recognizer = SFSpeechRecognizer(locale: Locale(identifier: identifier))
            recognizerLocaleIdentifier = identifier
        }
        return recognizer
    }

    // MARK: - Recognition task

    private func beginTask() throws {
        guard let recognizer = activeRecognizer() else {
            throw JarvisSpeechError.recognizerUnavailable
        }
        let onDeviceAvailable = recognizer.supportsOnDeviceRecognition
        guard recognizer.isAvailable || onDeviceAvailable else {
            throw JarvisSpeechError.unavailable
        }

        task?.cancel()
        task = nil
        requestBox.set(nil)

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.taskHint = .dictation
        // Без интернета или когда сервер недоступен — распознаём на устройстве,
        // если модель для языка скачана в системе; с сетью — снова на сервере.
        let useOnDevice = onDeviceAvailable && (!isOnline || !recognizer.isAvailable)
        request.requiresOnDeviceRecognition = useOnDevice
        requestBox.set(request)
        buffer = ""
        lastResultAt = Date()

        task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            let text = result?.bestTranscription.formattedString
            let isFinal = result?.isFinal ?? false
            let failed = error != nil
            Task { @MainActor [weak self] in
                self?.handle(text: text, isFinal: isFinal, failed: failed)
            }
        }
    }

    private func handle(text: String?, isFinal: Bool, failed: Bool) {
        guard isListening else { return }

        if failed {
            scheduleRestart()
            return
        }

        restartDelay = 0.3

        if let text {
            buffer = text
            lastResultAt = Date()
        }

        if isFinal {
            finishUtterance()
        }
    }

    /// After a pause in speech the recognizer keeps the last phrase open
    /// for too long, so a quiet timer closes the utterance instead.
    private func startSilenceTimer() {
        silenceTimer?.invalidate()
        silenceTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.checkSilence()
            }
        }
    }

    private func checkSilence() {
        guard isListening else { return }
        guard !buffer.isEmpty else { return }
        guard Date().timeIntervalSince(lastResultAt) > 1.0 else { return }
        finishUtterance()
    }

    private func finishUtterance() {
        let text = buffer.trimmingCharacters(in: .whitespacesAndNewlines)
        buffer = ""
        lastResultAt = Date()
        if !text.isEmpty {
            onUtterance?(text)
        }
        scheduleRestart(after: 0.05)
    }

    private func scheduleRestart(after delay: Double? = nil) {
        guard isListening, !isRestarting else { return }
        isRestarting = true
        let wait = delay ?? restartDelay
        restartDelay = min(restartDelay * 1.5, 4.0)
        DispatchQueue.main.asyncAfter(deadline: .now() + wait) { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.isRestarting = false
                guard self.isListening else { return }
                do {
                    try self.beginTask()
                } catch {
                    self.scheduleRestart()
                }
            }
        }
    }

    private func cancelTask() {
        task?.cancel()
        task = nil
    }

    // MARK: - Permissions

    private static func requestSpeechAuthorization() async -> Bool {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
    }

    private static func requestMicrophoneAccess() async -> Bool {
        await AVAudioApplication.requestRecordPermission()
    }

    // MARK: - Level

    /// Root-mean-square loudness of a buffer, scaled to 0...1 for the orb.
    private static func level(of buffer: AVAudioPCMBuffer) -> Double {
        guard let channel = buffer.floatChannelData?.pointee else { return 0 }
        let count = Int(buffer.frameLength)
        guard count > 0 else { return 0 }
        var sum: Float = 0
        for i in 0..<count {
            let sample = channel[i]
            sum += sample * sample
        }
        let rms = sqrt(sum / Float(count))
        let db = 20 * log10(max(rms, 0.000_01))
        let normalized = (Double(db) + 50) / 50
        return min(max(normalized, 0), 1)
    }
}

enum JarvisSpeechError: LocalizedError {
    case recognizerUnavailable
    case unavailable

    var errorDescription: String? {
        switch self {
        case .recognizerUnavailable:
            return "Распознавание речи сейчас недоступно."
        case .unavailable:
            return "Распознавание речи временно не отвечает."
        }
    }
}
