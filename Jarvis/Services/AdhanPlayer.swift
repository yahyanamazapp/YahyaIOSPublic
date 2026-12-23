//
//  AdhanPlayer.swift
//  Jarvis
//
//  Короткий звук азана: генерируется прямо в приложении, лежит в Library/Sounds,
//  звучит в уведомлении о намазе и по кнопке «Послушать».
//

import AVFoundation
import Foundation
import Observation

@MainActor
@Observable
final class AdhanPlayer: NSObject, AVAudioPlayerDelegate {

    static let shared = AdhanPlayer()
    static let soundFileName = "adhan.wav"
    private static let enabledKey = "AdamAdhanEnabled"

    var isEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: Self.enabledKey)
            SettingsSync.shared.push(.adhanEnabled)
            if !isEnabled {
                stop()
            }
        }
    }
    var isPlaying = false

    private var player: AVAudioPlayer?

    private override init() {
        if UserDefaults.standard.object(forKey: Self.enabledKey) == nil {
            isEnabled = true
        } else {
            isEnabled = UserDefaults.standard.bool(forKey: Self.enabledKey)
        }
        super.init()
    }

    /// Подхватывает настройку азана, пришедшую через iCloud с другого устройства.
    func adoptSyncedSettings() {
        guard let stored = UserDefaults.standard.object(forKey: Self.enabledKey) as? Bool,
              stored != isEnabled else { return }
        isEnabled = stored
    }

    // MARK: - Sound file

    /// Готовит файл звука в Library/Sounds и возвращает его адрес.
    @discardableResult
    func prepareSound() -> URL? {
        guard let directory = Self.soundsDirectory() else { return nil }
        let url = directory.appendingPathComponent(Self.soundFileName)
        if let data = try? Data(contentsOf: url), !data.isEmpty {
            return url
        }
        let data = Self.adhanWAV()
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    private static func soundsDirectory() -> URL? {
        FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first?
            .appendingPathComponent("Sounds", isDirectory: true)
    }

    // MARK: - Playback

    func toggle() {
        if isPlaying {
            stop()
        } else {
            play()
        }
    }

    func play() {
        guard let url = prepareSound() else { return }
        stop()
        do {
            try AVAudioSession.sharedInstance().setActive(true)
            let player = try AVAudioPlayer(contentsOf: url)
            player.delegate = self
            player.volume = 0.9
            player.prepareToPlay()
            player.play()
            self.player = player
            isPlaying = true
        } catch {
            isPlaying = false
        }
    }

    func stop() {
        player?.stop()
        player = nil
        isPlaying = false
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor [weak self] in
            self?.isPlaying = false
            self?.player = nil
        }
    }

    // MARK: - Adhan synthesis

    /// Короткий азан: несколько фраз напева в ладу хиджаз, около 20 секунд —
    /// это меньше 30 секунд, которые разрешены для звука уведомления.
    private static func adhanWAV() -> Data {
        let sampleRate = 22050.0

        let do4 = 293.66, miFlat4 = 311.13, faSharp4 = 369.99
        let sol4 = 392.00, la4 = 440.00, siFlat4 = 466.16, do5 = 523.25

        // (частота, длительность, пауза после)
        var notes: [(Double, Double, Double)] = []

        // «Аллаху акбар» — три раза.
        for _ in 0..<3 {
            notes.append((faSharp4, 0.42, 0.05))
            notes.append((faSharp4, 0.38, 0.05))
            notes.append((sol4, 0.55, 0.10))
            notes.append((la4, 0.95, 0.30))
        }
        // «Ашхаду алля иляха илля-Ллах».
        notes.append((sol4, 0.40, 0.05))
        notes.append((faSharp4, 0.40, 0.05))
        notes.append((miFlat4, 0.45, 0.05))
        notes.append((faSharp4, 0.45, 0.05))
        notes.append((do4, 1.30, 0.35))
        // Высокий «Аллаху акбар».
        notes.append((la4, 0.45, 0.05))
        notes.append((la4, 0.45, 0.05))
        notes.append((do5, 0.60, 0.10))
        notes.append((siFlat4, 0.50, 0.05))
        notes.append((la4, 1.40, 0.10))
        // Завершение.
        notes.append((faSharp4, 0.50, 0.05))
        notes.append((sol4, 0.50, 0.05))
        notes.append((la4, 0.60, 0.05))
        notes.append((faSharp4, 1.80, 0.20))

        var samples: [Int16] = []

        for (frequency, duration, gap) in notes {
            let count = Int(duration * sampleRate)
            let attack = max(Int(0.07 * sampleRate), 1)
            let release = max(Int(0.16 * sampleRate), 1)
            var phase = 0.0

            for i in 0..<count {
                let t = Double(i) / sampleRate
                // Лёгкое вибрато делает звук живым, похожим на голос.
                let vibrato = 1.0 + 0.008 * sin(2 * .pi * 5.2 * t)
                phase += 2 * .pi * frequency * vibrato / sampleRate
                let tone = sin(phase)
                    + 0.35 * sin(2 * phase)
                    + 0.18 * sin(3 * phase)
                    + 0.07 * sin(4 * phase)

                var envelope = 1.0
                if i < attack {
                    envelope = Double(i) / Double(attack)
                } else if i > count - release {
                    envelope = Double(max(count - i, 0)) / Double(release)
                }

                samples.append(int16(tone * envelope * 0.16))
            }

            let gapCount = Int(gap * sampleRate)
            if gapCount > 0 {
                samples.append(contentsOf: [Int16](repeating: 0, count: gapCount))
            }
        }

        return wavData(samples: samples, sampleRate: sampleRate)
    }

    private static func int16(_ value: Double) -> Int16 {
        let clamped = max(-1.0, min(1.0, value))
        return Int16(clamped * 32767.0)
    }

    private static func wavData(samples: [Int16], sampleRate: Double) -> Data {
        let sampleRateValue = UInt32(sampleRate)
        let channels: UInt16 = 1
        let bitsPerSample: UInt16 = 16
        let byteRate = sampleRateValue * UInt32(channels) * UInt32(bitsPerSample) / 8
        let blockAlign = channels * bitsPerSample / 8
        let dataSize = UInt32(samples.count * 2)
        let riffSize = 36 + dataSize

        var data = Data()
        data.append(contentsOf: Array("RIFF".utf8))
        data.appendLittle(riffSize)
        data.append(contentsOf: Array("WAVE".utf8))
        data.append(contentsOf: Array("fmt ".utf8))
        data.appendLittle(UInt32(16))
        data.appendLittle(UInt16(1))
        data.appendLittle(channels)
        data.appendLittle(sampleRateValue)
        data.appendLittle(byteRate)
        data.appendLittle(blockAlign)
        data.appendLittle(bitsPerSample)
        data.append(contentsOf: Array("data".utf8))
        data.appendLittle(dataSize)
        for sample in samples {
            var value = UInt16(bitPattern: sample).littleEndian
            withUnsafeBytes(of: &value) { data.append(contentsOf: $0) }
        }
        return data
    }
}

private extension Data {
    mutating func appendLittle<T: FixedWidthInteger>(_ value: T) {
        var little = value.littleEndian
        Swift.withUnsafeBytes(of: &little) { append(contentsOf: $0) }
    }
}
