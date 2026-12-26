//
//  JarvisViewModel.swift
//  Jarvis
//
//  Glues speech, the brain and the conversation together.
//

import Foundation
import Observation
import SwiftUI

struct JarvisMessage: Identifiable {
    enum Role {
        case user
        case jarvis
    }

    struct EventCard {
        let title: String
        let start: Date
        let end: Date
    }

    struct ForecastCard {
        let city: String
        let days: [WeatherDay]
    }

    struct ScheduleShareRequest: Identifiable {
        let id = UUID()
        let body: String
    }

    let id = UUID()
    let role: Role
    let text: String
    let date = Date()
    /// Shown under the text as a meeting card waiting for «да» or «нет».
    var card: EventCard?
    /// Shown as the hadith of the day card with a share button.
    var hadith: String?
    /// Shown as the week forecast card.
    var forecast: ForecastCard?
}

@MainActor
@Observable
final class JarvisViewModel {

    // MARK: - State

    let listener = SpeechListener()
    private let speaker = JarvisSpeaker()
    private let brain = JarvisBrain.shared

    var messages: [JarvisMessage] = []
    var isAwake = false
    var isSpeaking = false
    var isThinking = false
    var showPrayerScreen = false
    var showHadithsScreen = false
    var showFavoritesScreen = false
    var showHelpScreen = false
    var showTasbihScreen = false
    var showDuasScreen = false
    /// Когда нужно выбрать контакт и открыть сообщение с расписанием намаза.
    var scheduleShare: JarvisMessage.ScheduleShareRequest?
    var voiceReplies: Bool {
        didSet { UserDefaults.standard.set(voiceReplies, forKey: Self.voiceRepliesKey) }
    }
    var smartReplies: Bool {
        didSet { UserDefaults.standard.set(smartReplies, forKey: Self.smartRepliesKey) }
    }

    /// How long Jarvis keeps waiting for a command after hearing its name.
    private var awakeUntil: Date?
    private var awakeTimer: Timer?
    /// Микрофон был выключен на время речи и его нужно вернуть.
    private var resumeListeningAfterSpeech = false
    /// Последний ответ Яхьяа, чтобы уметь его повторить.
    private var lastReply: JarvisReply?

    static let wakeWords = ["я хья", "яхья", "yahya", "hey yahya"]
    private static let voiceRepliesKey = "JarvisVoiceReplies"
    private static let smartRepliesKey = "JarvisSmartReplies"

    // MARK: - Init

    init() {
        if UserDefaults.standard.object(forKey: Self.voiceRepliesKey) == nil {
            voiceReplies = true
        } else {
            voiceReplies = UserDefaults.standard.bool(forKey: Self.voiceRepliesKey)
        }
        if UserDefaults.standard.object(forKey: Self.smartRepliesKey) == nil {
            smartReplies = true
        } else {
            smartReplies = UserDefaults.standard.bool(forKey: Self.smartRepliesKey)
        }

        listener.onUtterance = { [weak self] text in
            self?.handle(text)
        }
        speaker.onStart = { [weak self] in
            Task { @MainActor [weak self] in
                self?.isSpeaking = true
            }
        }
        speaker.onFinish = { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.isSpeaking = false
                self.resumeAfterSpeech()
            }
        }

        // При открытии приложения показываем хадис дня карточкой в чате.
        if let hadith = HadithStore.hadithOfTheDay() {
            messages.append(JarvisMessage(
                role: .jarvis,
                text: Lang.tr("Хадис дня", "Күннің хадисі", "Kunning hadisi"),
                hadith: hadith
            ))
        }
    }

    // MARK: - Listening

    func toggleListening() async {
        if isSpeaking {
            stopSpeaking()
            return
        }
        if listener.isListening {
            resumeListeningAfterSpeech = false
            listener.stop()
            setAwake(false)
        } else {
            await listener.start()
        }
    }

    var statusText: String {
        if listener.isStarting { return Lang.tr("Включаю микрофон…", "Микрофон қосылып жатыр…", "Mikrofon yoqilmoqda…") }
        if isSpeaking { return Lang.tr("Говорю…", "Айтып жатырмын…", "Aytmoqdaman…") }
        if let error = listener.errorMessage, !listener.isListening { return error }
        if !listener.isListening { return Lang.tr("Нажмите на кнопку — я слушаю «Яхья»", "Түймені басыңыз — мен «Яхья» дегенді тыңдаймын", "Tugmani bosing — men «Yahya» deb eshitaman") }
        if isAwake { return Lang.tr("Слушаю команду…", "Команданы тыңдап тұрмын…", "Buyruqni tinglayapman…") }
        return Lang.tr("Скажите «Яхья»", "«Яхья» деңіз", "«Yahya» deng")
    }

    // MARK: - Wake word

    private func handle(_ utterance: String) {
        let text = JarvisBrain.normalize(utterance)
        guard !text.isEmpty else { return }

        if let range = wakeRange(in: text) {
            // "Яхья" on its own, or followed by the command straight away.
            let command = String(text[range.upperBound...]).trimmingCharacters(in: .whitespaces)
            if command.isEmpty {
                setAwake(true)
                append(.jarvis, "Слушаю.")
                speak("Слушаю.")
            } else {
                run(command)
            }
            return
        }

        if isAwake {
            run(text)
        }
    }

    private func wakeRange(in text: String) -> Range<String.Index>? {
        let words = Self.wakeWords.sorted { $0.count > $1.count }
        for word in words {
            if let range = text.range(of: word) {
                return range
            }
        }
        return nil
    }

    private func setAwake(_ awake: Bool) {
        isAwake = awake
        awakeTimer?.invalidate()
        awakeTimer = nil
        if awake {
            awakeUntil = Date().addingTimeInterval(12)
            awakeTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self, let until = self.awakeUntil else { return }
                    if Date() > until {
                        self.setAwake(false)
                    }
                }
            }
        } else {
            awakeUntil = nil
        }
    }

    // MARK: - Commands

    /// Runs a typed or spoken command.
    func submit(_ raw: String) {
        let text = JarvisBrain.normalize(raw)
        guard !text.isEmpty else { return }

        if let range = wakeRange(in: text) {
            let command = String(text[range.upperBound...]).trimmingCharacters(in: .whitespaces)
            if command.isEmpty {
                setAwake(true)
                append(.jarvis, "Слушаю.")
                speak("Слушаю.")
            } else {
                run(command)
            }
        } else {
            run(text)
        }
    }

    private func run(_ command: String) {
        guard !command.isEmpty else { return }
        setAwake(false)
        append(.user, command)

        if isRepeatCommand(command) {
            repeatLastReply()
            return
        }

        isThinking = true

        Task { [weak self] in
            guard let self else { return }
            let reply = await self.brain.respond(to: command, smartReplies: self.smartReplies)
            self.isThinking = false
            self.lastReply = reply
            var card: JarvisMessage.EventCard?
            if let draft = reply.eventDraft {
                card = JarvisMessage.EventCard(title: draft.title, start: draft.start, end: draft.end)
            }
            var forecast: JarvisMessage.ForecastCard?
            if let days = reply.forecastDays, !days.isEmpty {
                forecast = JarvisMessage.ForecastCard(city: PrayerTimesService.shared.cityName, days: days)
            }
            self.append(.jarvis, reply.text, card: card, hadith: reply.hadithText, forecast: forecast)
            if let draft = reply.messageDraft {
                MessageComposer.present(draft)
            }
            if reply.showPrayerScreen == true {
                self.showPrayerScreen = true
            }
            if reply.showHadithsScreen == true {
                self.showHadithsScreen = true
            }
            if reply.showFavoritesScreen == true {
                self.showFavoritesScreen = true
            }
            if reply.showHelpScreen == true {
                self.showHelpScreen = true
            }
            if reply.showTasbihScreen == true {
                self.showTasbihScreen = true
            }
            if reply.showDuasScreen == true {
                self.showDuasScreen = true
            }
            if let card = reply.scheduleCard {
                StoryShare.shareSchedule(
                    cityName: card.city,
                    dateText: card.dateText,
                    rows: card.rows,
                    fallbackText: reply.shareScheduleBody ?? ""
                )
            } else if let body = reply.shareScheduleBody {
                self.scheduleShare = JarvisMessage.ScheduleShareRequest(body: body)
            }
            self.speak(reply.spoken ?? reply.text)
        }
    }

    private func append(_ role: JarvisMessage.Role, _ text: String, card: JarvisMessage.EventCard? = nil, hadith: String? = nil, forecast: JarvisMessage.ForecastCard? = nil) {
        messages.append(JarvisMessage(role: role, text: text, card: card, hadith: hadith, forecast: forecast))
        if messages.count > 60 {
            messages.removeFirst(messages.count - 60)
        }
    }

    // MARK: - Repeat

    private static let repeatTails: Set<String> = [
        "еще", "раз", "пожалуйста", "ответ", "последнее", "это", "свой", "ответ",
    ]

    private func isRepeatCommand(_ command: String) -> Bool {
        let words = command.split(separator: " ").map(String.init)
        guard let first = words.first else { return false }
        if first == "repeat" || first == "again" {
            return words.dropFirst().allSatisfy { ["it", "that", "please", "again", "answer", "last"].contains($0) }
        }
        guard first == "повтори" || first == "повторить" else { return false }
        return words.dropFirst().allSatisfy { Self.repeatTails.contains($0) }
    }

    /// «Яхья, повтори» — ещё раз озвучивает и показывает последний ответ.
    private func repeatLastReply() {
        guard let reply = lastReply else {
            let text = Lang.tr(
                "Я ещё ничего не отвечал. Спросите что-нибудь или скажите «помощь».",
                "Мен әлі ештеңе айтқан жоқпын. Бірдеңе сұраңыз немесе «көмек» деп айтыңыз.",
                "Men hali hech narsa aytmadim. Nimadir soʻrang yoki «yordam» deng."
            )
            let shown = Talk.isEnglish ? "I haven't answered anything yet. Ask me something or say «help»." : text
            append(.jarvis, shown)
            speak(shown)
            return
        }

        var card: JarvisMessage.EventCard?
        if let draft = reply.eventDraft {
            card = JarvisMessage.EventCard(title: draft.title, start: draft.start, end: draft.end)
        }
        var forecast: JarvisMessage.ForecastCard?
        if let days = reply.forecastDays, !days.isEmpty {
            forecast = JarvisMessage.ForecastCard(city: PrayerTimesService.shared.cityName, days: days)
        }

        append(.jarvis, reply.text, card: card, hadith: reply.hadithText, forecast: forecast)
        speak(reply.spoken ?? reply.text)
    }

    private func speak(_ text: String) {
        guard voiceReplies else { return }
        // Пока Яхья говорит, микрофон выключен: голос не попадает в распознавание
        // и не мешает ему, а после ответа слух возвращается сам.
        if listener.isListening {
            listener.stop()
            resumeListeningAfterSpeech = true
        }
        speaker.speak(text, language: Talk.voiceLanguage)
    }

    func stopSpeaking() {
        speaker.stop()
        isSpeaking = false
        resumeAfterSpeech()
    }

    private func resumeAfterSpeech() {
        guard resumeListeningAfterSpeech else { return }
        resumeListeningAfterSpeech = false
        Task { [weak self] in
            await self?.listener.start()
        }
    }
}
