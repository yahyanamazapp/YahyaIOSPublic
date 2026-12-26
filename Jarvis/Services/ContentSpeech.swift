//
//  ContentSpeech.swift
//  Jarvis
//
//  Озвучка хадисов и дуа: мягкий мужской русский голос, а для аятов —
//  чтение шейха Мишари Рашида Аль-Афаси (открытые записи everyayah.com).
//

import AVFoundation
import Foundation

@MainActor
final class ContentSpeech: NSObject, AVAudioPlayerDelegate {

    static let shared = ContentSpeech()

    private let synthesizer = AVSpeechSynthesizer()
    private var audioPlayer: AVAudioPlayer?
    private var queue: [URL] = []
    private var onFail: (() -> Void)?
    private var generation = 0

    private override init() {
        super.init()
    }

    func speak(_ text: String) {
        stopAudio()
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = Self.maleVoice()
        utterance.rate = 0.45
        utterance.pitchMultiplier = 0.9
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        synthesizer.speak(utterance)
    }

    func stop() {
        generation += 1
        queue = []
        onFail = nil
        stopAudio()
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }

    /// Пробует включить чтение аята шейхом. Возвращает false, если ссылки нет.
    @discardableResult
    func playAyah(source: String, fallback: @escaping () -> Void) -> Bool {
        play(urls: Self.ayahURLs(source: source), fallback: fallback)
    }

    /// Включает запись дуа из ресурсов приложения (имя файла без расширения).
    @discardableResult
    func playDuaAudio(_ name: String, fallback: @escaping () -> Void) -> Bool {
        guard let url = Bundle.main.url(forResource: name, withExtension: "mp3") else { return false }
        return play(urls: [url], fallback: fallback)
    }

    private func play(urls: [URL], fallback: @escaping () -> Void) -> Bool {
        guard !urls.isEmpty else { return false }
        stopAudio()
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        generation += 1
        let token = generation
        queue = urls
        onFail = fallback
        playNext(token: token)
        return true
    }

    private func playNext(token: Int) {
        guard token == generation else { return }
        guard let url = queue.first else {
            stopAudio()
            return
        }
        queue.removeFirst()
        if url.isFileURL {
            guard let data = try? Data(contentsOf: url), !data.isEmpty else {
                fallback(token: token)
                return
            }
            start(data: data, token: token)
            return
        }
        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            DispatchQueue.main.async {
                guard let self, token == self.generation else { return }
                guard let data, !data.isEmpty else {
                    self.fallback(token: token)
                    return
                }
                self.start(data: data, token: token)
            }
        }.resume()
    }

    private func start(data: Data, token: Int) {
        guard token == generation else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            let player = try AVAudioPlayer(data: data)
            player.delegate = self
            self.audioPlayer = player
            player.play()
        } catch {
            fallback(token: token)
        }
    }

    private func fallback(token: Int) {
        guard token == generation else { return }
        let callback = onFail
        onFail = nil
        queue = []
        stopAudio()
        callback?()
    }

    private func stopAudio() {
        audioPlayer?.stop()
        audioPlayer = nil
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            if flag {
                self.playNext(token: self.generation)
            } else {
                self.fallback(token: self.generation)
            }
        }
    }

    private static func maleVoice() -> AVSpeechSynthesisVoice? {
        let voices = AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix("ru") }
        if let named = voices.first(where: {
            let name = $0.name.lowercased()
            return name.contains("yuri") || name.contains("pavel") || name.contains("dmitri")
        }) {
            return named
        }
        let males = voices.filter { $0.gender == .male }
        if let best = males.max(by: { rank($0.quality) < rank($1.quality) }) {
            return best
        }
        if let male = AVSpeechSynthesisVoice(language: "ru-RU") {
            return male
        }
        return voices.first
    }

    private static func rank(_ quality: AVSpeechSynthesisVoiceQuality) -> Int {
        switch quality {
        case .premium: return 3
        case .enhanced: return 2
        default: return 1
        }
    }

    private static let quranRefRegex = try! NSRegularExpression(
        pattern: "(\\d{1,3})\\s*:\\s*(\\d{1,3})(?:\\s*[–\\-—]\\s*(\\d{1,3}))?"
    )

    static func ayahURLs(source: String) -> [URL] {
        let isQuran = source.contains("Коран") || source.lowercased().contains("аят")
        guard isQuran else { return [] }
        let range = NSRange(source.startIndex..<source.endIndex, in: source)
        guard let match = quranRefRegex.firstMatch(in: source, range: range) else { return [] }
        func group(_ index: Int) -> String? {
            guard let r = Range(match.range(at: index), in: source) else { return nil }
            return String(source[r])
        }
        guard let surah = group(1).flatMap(Int.init),
              let first = group(2).flatMap(Int.init) else { return [] }
        let last = group(3).flatMap(Int.init) ?? first
        guard (1...114).contains(surah), (1...286).contains(first) else { return [] }
        let end = (last >= first && last <= 286) ? last : first
        return (first...min(end, first + 10)).compactMap { ayah in
            URL(string: String(format: "https://everyayah.com/data/Alafasy_128kbps/%03d%03d.mp3", surah, ayah))
        }
    }
}
