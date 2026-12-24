//
//  JarvisSpeaker.swift
//  Jarvis
//
//  Speaks Яхья's answers aloud. Uses its own playback audio session,
//  so the voice is heard even while the microphone was listening before.
//

import AVFoundation
import Foundation

enum VoiceGender: String {
    case female
    case male
}

final class JarvisSpeaker: NSObject, AVSpeechSynthesizerDelegate {

    private let synthesizer = AVSpeechSynthesizer()
    private var current: AVSpeechUtterance?

    /// Called on the main thread when speech starts.
    var onStart: (() -> Void)?
    /// Called on the main thread when speech ends or is stopped.
    var onFinish: (() -> Void)?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String, language: String = "ru-RU") {
        configureSession()

        // Заглушаем прошлую фразу, не сообщая о её завершении:
        // иначе микрофон включился бы посреди новой.
        if synthesizer.isSpeaking || synthesizer.isPaused {
            current = nil
            synthesizer.stopSpeaking(at: .immediate)
        }

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = Self.voice(for: language)
        utterance.rate = Self.rate
        utterance.pitchMultiplier = 0.94
        utterance.volume = 1.0
        synthesizer.speak(utterance)
        current = utterance
    }

    func stop() {
        current = nil
        if synthesizer.isSpeaking || synthesizer.isPaused {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }

    private func configureSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [.duckOthers])
        try? session.setActive(true)
    }

    /// Голос выбирается из русских голосов нужного пола (женский или мужской),
    /// а при равных — лучшего качества; выбор и скорость берутся из настроек.
    private static func voice(for language: String) -> AVSpeechSynthesisVoice? {
        let prefix = String(language.prefix(2))
        let voices = AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix(prefix) }

        let genderRaw = UserDefaults.standard.string(forKey: "AdamVoiceGender") ?? VoiceGender.female.rawValue
        let wanted: AVSpeechSynthesisVoiceGender = genderRaw == VoiceGender.male.rawValue ? .male : .female
        let matching = voices.filter { $0.gender == wanted }
        if let best = matching.max(by: { qualityRank($0.quality) < qualityRank($1.quality) }) {
            return best
        }
        if let fallback = AVSpeechSynthesisVoice(language: language) {
            return fallback
        }
        return voices.first
    }

    private static func qualityRank(_ quality: AVSpeechSynthesisVoiceQuality) -> Int {
        switch quality {
        case .premium: return 3
        case .enhanced: return 2
        default: return 1
        }
    }

    private static var rate: Float {
        let stored = UserDefaults.standard.object(forKey: "AdamVoiceRate") as? Double
        let value = stored ?? Double(AVSpeechUtteranceDefaultSpeechRate)
        return Float(min(max(value, 0.35), 0.65))
    }

    // MARK: - AVSpeechSynthesizerDelegate

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        guard utterance === current else { return }
        DispatchQueue.main.async { [weak self] in
            self?.onStart?()
        }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        guard utterance === current else { return }
        current = nil
        DispatchQueue.main.async { [weak self] in
            self?.onFinish?()
        }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        guard utterance === current else { return }
        current = nil
        DispatchQueue.main.async { [weak self] in
            self?.onFinish?()
        }
    }
}
