//
//  JarvisBrain.swift
//  Jarvis
//
//  Understands spoken commands and carries them out on the phone.
//

import AVFoundation
import Contacts
import EventKit
import Foundation
import UIKit
import UserNotifications

struct PrayerScheduleCard {
    let city: String
    let dateText: String
    let rows: [(name: String, time: String, isNext: Bool)]
}

struct JarvisReply {
    var text: String
    /// What Jarvis says aloud; the text is used when this is nil.
    var spoken: String?
    /// Set when Jarvis is waiting for a «да» or «нет» before saving an event.
    var eventDraft: CalendarEventDraft?
    /// Set when the new-message window should open with the recipient and text ready.
    var messageDraft: MessageDraft?
    /// Set when the prayer screen should open.
    var showPrayerScreen: Bool?
    /// Set when the reply shows the hadith of the day as a card in the chat.
    var hadithText: String?
    /// Set when the screen with all hadiths should open.
    var showHadithsScreen: Bool?
    /// Set when the favorites screen should open.
    var showFavoritesScreen: Bool?
    /// Set when the reply shows the week forecast as a card in the chat.
    var forecastDays: [WeatherDay]?
    /// Set when the help screen should open.
    var showHelpScreen: Bool?
    /// Set when the tasbih screen should open.
    var showTasbihScreen: Bool?
    /// Set when the dua screen should open.
    var showDuasScreen: Bool?
    /// Set when a contact should be chosen and a message with this text sent.
    var shareScheduleBody: String?
    /// Set when the prayer schedule should be shared as a story card.
    var scheduleCard: PrayerScheduleCard?
}

@MainActor
final class JarvisBrain {

    static let shared = JarvisBrain()
    private init() {}

    /// The meeting shown as a card in the chat, waiting for «да» or «нет».
    private var pendingEvent: CalendarEventDraft?

    // MARK: - Entry point

    func respond(to raw: String, smartReplies: Bool = true) async -> JarvisReply {
        let text = Self.normalize(raw)
        guard !text.isEmpty else {
            return JarvisReply(text: Talk.say("Слушаю.", "Listening."))
        }

        if let reply = await scheduleShareReply(text) { return reply }
        if let reply = await fastingReply(text) { return reply }
        if Talk.isEnglish, let reply = await englishReply(text) {
            return reply
        }

        let reply = await russianReply(raw: raw, text: text, smartReplies: smartReplies)
        return Talk.isEnglish ? Self.translated(reply) : reply
    }

    private func russianReply(raw: String, text: String, smartReplies: Bool) async -> JarvisReply {
        // A meeting is waiting for confirmation on the card in the chat.
        if let pending = pendingEvent {
            if isConfirmation(text) {
                pendingEvent = nil
                return await saveEvent(pending)
            }
            if isCancellation(text) {
                pendingEvent = nil
                return JarvisReply(text: "Хорошо, отменяю встречу.")
            }
        }

        if let reply = await weekWeatherReply(text) { return reply }
        if isWeatherRequest(text) { return await weatherReply(text) }
        if isMorningGreeting(text) { return await briefing() }
        if let reply = smallTalk(text) { return reply }
        if let reply = clock(text) { return reply }
        if let reply = battery(text) { return reply }
        if let reply = await flashlight(text) { return reply }
        if let reply = brightness(text) { return reply }
        if let reply = await reminder(text) { return reply }
        if let reply = await timer(text) { return reply }
        if let reply = await call(text) { return reply }
        if let reply = await prayerTimeReply(text) { return reply }
        if let reply = prayerScreenReply(text) { return reply }
        if let reply = tasbihScreenReply(text) { return reply }
        if let reply = duasScreenReply(text) { return reply }
        if let reply = await homeReply(text) { return reply }
        if let reply = await openApp(text) { return reply }
        if let reply = await openShortcut(text) { return reply }
        if let reply = await webSearch(text) { return reply }
        if let reply = await messageReply(text) { return reply }
        if let reply = await eventReply(raw) { return reply }
        if let reply = favoritesScreenReply(text) { return reply }
        if let reply = favoriteHadithReply(text) { return reply }
        if let reply = hadithReply(text) { return reply }

        return await freeform(text, smartReplies: smartReplies)
    }

    // MARK: - Prayer schedule in a message

    /// «Отправь расписание намаза» — открывается карточка с временами
    /// намаза на сегодня, как у дуа и хадисов, и меню «Поделиться».
    private func scheduleShareReply(_ text: String) async -> JarvisReply? {
        let asksSend = text.contains("отправ") || text.contains("скинь") || text.contains("пошли")
            || text.contains("подел") || text.contains("send") || text.contains("share")
        let asksPrayer = text.contains("намаз") || text.contains("prayer") || text.contains("salah")
        let asksSchedule = text.contains("расписан") || text.contains("времен") || text.contains("schedule")
            || text.contains("times")
        guard asksSend, asksPrayer, asksSchedule else { return nil }

        let service = PrayerTimesService.shared
        if service.schedule.isEmpty { await service.refresh() }
        let times = service.todayTimes
        guard !times.isEmpty else {
            return JarvisReply(text: Talk.say(
                "Время намаза на сегодня пока не загружено. Проверьте интернет и попробуйте ещё раз.",
                "Prayer times today are not loaded yet. Please check the internet and try again."
            ))
        }

        let list = times
            .map { "\($0.name) — \(Self.clockText($0.date, timeZone: service.timeZone))" }
            .joined(separator: "\n")
        let body = Talk.say(
            "Расписание намаза на сегодня, \(service.cityName):\n\(list)",
            "Prayer times today, \(service.cityName):\n\(list)"
        )

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: Talk.isEnglish ? "en_US" : "ru_RU")
        formatter.dateFormat = Talk.isEnglish ? "MMMM d, yyyy" : "d MMMM yyyy"
        let dateText = formatter.string(from: Date())

        let now = Date()
        var nextChosen = false
        let rows: [(name: String, time: String, isNext: Bool)] = times.map { prayer in
            let clock = Self.clockText(prayer.date, timeZone: service.timeZone)
            var isNext = false
            if !nextChosen && prayer.date > now {
                isNext = true
                nextChosen = true
            }
            return (prayer.name, clock, isNext)
        }

        return JarvisReply(
            text: Talk.say(
                "Открываю карточку с расписанием намаза — выберите, куда отправить.",
                "Opening the prayer times card — choose where to share it."
            ),
            shareScheduleBody: body,
            scheduleCard: PrayerScheduleCard(city: service.cityName, dateText: dateText, rows: rows)
        )
    }

    // MARK: - Iftar and suhur countdown

    /// «Сколько до ифтара» — до Магриба на сегодня; «сколько до сухура» — до Фаджра.
    /// После наступления времени говорит, что оно уже наступило.
    private func fastingReply(_ text: String) async -> JarvisReply? {
        let isIftar = text.contains("ифтар") || text.contains("магриб") || text.contains("iftar") || text.contains("maghrib")
        let isSuhur = text.contains("сухур") || text.contains("сахур") || text.contains("suhur") || text.contains("sehri")
            || text.contains("фаджр") || text.contains("fajr")
        guard isIftar || isSuhur else { return nil }

        let asks = text.contains("сколько") || text.contains("когда") || text.contains("осталось")
            || text.contains("через") || text.contains("until") || text.contains("how long")
            || text.contains("when") || text.contains("left")
        guard asks else { return nil }

        let service = PrayerTimesService.shared
        if service.schedule.isEmpty { await service.refresh() }
        let now = Date()

        if isIftar {
            guard let maghrib = service.todayPrayer(key: "Maghrib") else {
                return JarvisReply(text: Talk.say(
                    "Время намаза пока не загружено. Проверьте интернет и попробуйте ещё раз.",
                    "Prayer times are not loaded yet. Please check the internet and try again."
                ))
            }
            if maghrib.date <= now {
                let time = Self.clockText(maghrib.date, timeZone: service.timeZone)
                return JarvisReply(text: Talk.say(
                    "Время ифтара уже наступило: Магриб был в \(time).",
                    "Iftar time has already come: Maghrib was at \(time)."
                ))
            }
            return countdownReply(to: maghrib, prayerName: "Магриб", eventRu: "ифтара", eventEn: "Iftar",
                                  service: service, now: now)
        }

        guard let fajr = service.nextPrayer(key: "Fajr", after: now) else {
            return JarvisReply(text: Talk.say(
                "Время намаза пока не загружено. Проверьте интернет и попробуйте ещё раз.",
                "Prayer times are not loaded yet. Please check the internet and try again."
            ))
        }
        if fajr.date <= now {
            return JarvisReply(text: Talk.say("Время сухура уже наступило.", "Suhur time has already come."))
        }
        return countdownReply(to: fajr, prayerName: "Фаджр", eventRu: "сухура", eventEn: "Suhur",
                              service: service, now: now)
    }

    private func countdownReply(to prayer: PrayerTime, prayerName: String, eventRu: String, eventEn: String,
                                service: PrayerTimesService, now: Date) -> JarvisReply {
        let minutes = max(1, Int((prayer.date.timeIntervalSince(now) / 60).rounded(.up)))
        let time = Self.clockText(prayer.date, timeZone: service.timeZone)
        let phrase = Self.remainingPhrase(minutes)
        return JarvisReply(text: Talk.say(
            "До \(eventRu) осталось \(phrase) (\(prayerName) в \(time)).",
            "\(eventEn) is in \(phrase) (\(prayerName) at \(time))."
        ))
    }

    private static func remainingPhrase(_ minutes: Int) -> String {
        if Talk.isEnglish {
            if minutes < 60 { return "\(minutes) \(minutes == 1 ? "minute" : "minutes")" }
            let hours = minutes / 60
            let rest = minutes % 60
            var part = "\(hours) \(hours == 1 ? "hour" : "hours")"
            if rest > 0 { part += " \(rest) \(rest == 1 ? "minute" : "minutes")" }
            return part
        }
        if minutes < 60 {
            return "\(minutes) \(plural(minutes, "минуту", "минуты", "минут"))"
        }
        let hours = minutes / 60
        let rest = minutes % 60
        var part = "\(hours) \(plural(hours, "час", "часа", "часов"))"
        if rest > 0 {
            part += " \(rest) \(plural(rest, "минуту", "минуты", "минут"))"
        }
        return part
    }

    // MARK: - English commands

    private func englishReply(_ text: String) async -> JarvisReply? {
        // Приветствия и мелкий разговор
        if text.contains("assalam") || text.contains("asalam") || text.contains("salaam") {
            return JarvisReply(text: "Wa alaykum assalam wa rahmatullah!")
        }
        if text == "hello" || text.hasPrefix("hello ") || text == "hi" || text.hasPrefix("hi ")
            || text == "hey" || text.hasPrefix("hey yahya") {
            return JarvisReply(text: "Assalamu alaykum! How can I help?")
        }
        if text.contains("who are you") || text.contains("your name") {
            return JarvisReply(text: "I am Yahya, your Muslim voice assistant. I remind you about prayer times, send you hadiths from Sahih al-Bukhari and help with your phone.")
        }
        if text.contains("thank") {
            return JarvisReply(text: "Alhamdulillah. You're welcome.")
        }
        if text.contains("how are you") {
            return JarvisReply(text: "Alhamdulillah, everything is fine.")
        }
        if text == "help" || text.contains("what can you do") || text.contains("commands") {
            return JarvisReply(text: "Opening help.", showHelpScreen: true)
        }

        // Намаз
        if text.contains("prayer") || text.contains("salah") || text.contains("namaz") {
            if text.contains("open") || text.contains("screen") {
                return JarvisReply(text: "Opening the prayer screen.", showPrayerScreen: true)
            }
            let service = PrayerTimesService.shared
            if service.schedule.isEmpty { await service.refresh() }
            let now = Date()

            // «When are tomorrow's prayers» — все времена на завтра.
            if text.contains("tomorrow") {
                let times = service.tomorrowTimes
                guard !times.isEmpty else {
                    return JarvisReply(text: "Tomorrow's prayer times are not loaded yet. Please check the internet and try again.")
                }
                let list = times
                    .map { "\($0.name) — \(Self.clockText($0.date, timeZone: service.timeZone))" }
                    .joined(separator: ", ")
                return JarvisReply(text: "Prayer times tomorrow, \(service.cityName): \(list).")
            }

            if text.contains("time") && !text.contains("next") && !text.contains("when") {
                let times = service.todayTimes
                guard !times.isEmpty else {
                    return JarvisReply(text: "Prayer times are not loaded yet. Please check the internet and try again.")
                }
                let list = times
                    .map { "\($0.name) — \(Self.clockText($0.date, timeZone: service.timeZone))" }
                    .joined(separator: ", ")
                return JarvisReply(text: "Prayer times today, \(service.cityName): \(list).")
            }
            guard let next = service.nextPrayer(after: now) else {
                return JarvisReply(text: "Prayer times are not loaded yet. Please check the internet and try again.")
            }
            let minutes = Int((next.date.timeIntervalSince(now) / 60).rounded(.up))
            if minutes <= 0 {
                return JarvisReply(text: "It is time for «\(next.name)» prayer now.")
            }
            return JarvisReply(text: "The next prayer is «\(next.name)», in \(minutes) \(minutes == 1 ? "minute" : "minutes").")
        }

        // Хадисы
        if text.contains("hadith") {
            if text.contains("favorite") || text.contains("favourite") {
                let all = HadithStore.load()
                let favorites = FavoritesStore.shared.favorites
                let ordered = all.filter { favorites.contains($0) } + favorites.subtracting(all).sorted()
                guard !ordered.isEmpty else {
                    return JarvisReply(text: "Your favorites are empty. Tap the heart on a hadith, and I will read it aloud.")
                }
                if favoriteReadIndex >= ordered.count { favoriteReadIndex = 0 }
                let hadith = ordered[favoriteReadIndex]
                favoriteReadIndex += 1
                return JarvisReply(text: "Favorite hadith", spoken: "Hadith from Sahih al-Bukhari: \(hadith)", hadithText: hadith)
            }
            if text.contains("all") || text.contains("list") || text.contains("open") || text.contains("show") {
                return JarvisReply(text: "Opening the hadiths.", showHadithsScreen: true)
            }
            guard let hadith = HadithStore.hadithOfTheDay() else {
                return JarvisReply(text: "Hadiths are not loaded yet.")
            }
            return JarvisReply(text: "Hadith of the day", spoken: "Hadith from Sahih al-Bukhari: \(hadith)", hadithText: hadith)
        }
        if (text.contains("favorites") || text.contains("favourites")) && (text.contains("open") || text.contains("show")) {
            return JarvisReply(text: "Opening favorites.", showFavoritesScreen: true)
        }
        if text.contains("tasbih") || text.contains("dhikr") {
            if text.contains("open") || text.contains("show") || text.contains("screen") || text.contains("start") {
                return JarvisReply(text: "Opening tasbih.", showTasbihScreen: true)
            }
        }
        if text.contains("dua") {
            if text.contains("open") || text.contains("show") || text.contains("screen") || text.hasPrefix("dua") {
                return JarvisReply(text: "Opening dua.", showDuasScreen: true)
            }
        }

        // Погода
        if text.contains("weather") || text.contains("forecast") {
            let namedCity = PrayerCity.find(in: text)
            if text.contains("week") || text.contains("7 day") || text.contains("seven day") {
                let city = namedCity ?? PrayerTimesService.shared.city
                do {
                    let days = try await WeatherService.shared.weekForecast(for: city)
                    var spoken = "Forecast for \(city.name)."
                    if days.count > 1 {
                        spoken += " Tomorrow \(weatherConditionText(days[1].condition)), from \(degrees(days[1].low)) to \(degrees(days[1].high))."
                    }
                    if days.count > 2 {
                        spoken += " The day after tomorrow \(weatherConditionText(days[2].condition)), from \(degrees(days[2].low)) to \(degrees(days[2].high))."
                    }
                    return JarvisReply(text: "Week forecast — \(city.name)", spoken: spoken, forecastDays: days)
                } catch {
                    return JarvisReply(text: "Could not get the forecast. Please check the internet and try again.")
                }
            }
            do {
                let snapshot: WeatherSnapshot
                if let city = namedCity {
                    snapshot = try await WeatherService.shared.currentWeather(for: city)
                } else {
                    snapshot = try await WeatherService.shared.currentAndForecast()
                }
                let place = snapshot.place.map { " in \($0)" } ?? ""
                return JarvisReply(text: "Now\(place) \(weatherConditionText(snapshot.condition)), \(degrees(snapshot.temperature)), feels like \(degrees(snapshot.apparent)). Today from \(degrees(snapshot.todayLow)) to \(degrees(snapshot.todayHigh)).")
            } catch {
                return JarvisReply(text: "Could not get the weather. Please check the internet and try again.")
            }
        }

        // Время и дата
        if text.contains("what time") || text == "time" || text.contains("current time") {
            return JarvisReply(text: "It is \(Self.clockText(Date(), timeZone: PrayerTimesService.shared.timeZone)).")
        }
        if text.contains("what date") || text == "date" || text.contains("today's date") || text.contains("what day is it") {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US")
            formatter.dateFormat = "EEEE, d MMMM"
            return JarvisReply(text: "Today is \(formatter.string(from: Date())).")
        }

        // Батарея
        if text.contains("battery") {
            UIDevice.current.isBatteryMonitoringEnabled = true
            let level = UIDevice.current.batteryLevel
            if level < 0 { return JarvisReply(text: "The battery level is not available right now.") }
            let percent = Int((level * 100).rounded())
            var state = ""
            if UIDevice.current.batteryState == .charging { state = " The phone is charging." }
            if UIDevice.current.batteryState == .full { state = " The battery is full." }
            return JarvisReply(text: "Battery level is \(percent) percent.\(state)")
        }

        // Фонарик
        if text.contains("flashlight") || text.contains("torch") {
            guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else {
                return JarvisReply(text: "The flashlight is not available on this device.")
            }
            let wantsOff = text.contains("off")
            do {
                try device.lockForConfiguration()
                defer { device.unlockForConfiguration() }
                if wantsOff {
                    device.torchMode = .off
                } else {
                    try device.setTorchModeOn(level: 1.0)
                }
                return JarvisReply(text: wantsOff ? "Flashlight is off." : "Flashlight is on.")
            } catch {
                return JarvisReply(text: "Could not switch the flashlight.")
            }
        }

        // Яркость
        if text.contains("brightness") {
            let screen = UIScreen.main
            var value = screen.brightness
            if text.contains("max") {
                value = 1.0
            } else if text.contains("min") {
                value = 0.0
            } else if text.contains("up") || text.contains("brighter") || text.contains("more") {
                value = min(1.0, value + 0.2)
            } else if text.contains("down") || text.contains("dimmer") || text.contains("less") {
                value = max(0.0, value - 0.2)
            } else if let number = number(in: text) {
                value = min(max(number / 100.0, 0.0), 1.0)
            } else {
                return JarvisReply(text: "Say, for example: «Yahya, brightness up» or «Yahya, brightness 50 percent».")
            }
            screen.brightness = value
            return JarvisReply(text: "Brightness is \(Int((value * 100).rounded())) percent.")
        }

        // Таймер и напоминания
        if text.contains("remind") || text.contains("reminder") {
            guard let seconds = delay(in: text) else {
                return JarvisReply(text: "For how long? Say, for example: «Yahya, remind me in 10 minutes to call mom».")
            }
            var body = "Reminder"
            if let range = text.range(of: " to ") {
                let tail = String(text[range.upperBound...]).trimmingCharacters(in: .whitespaces)
                if !tail.isEmpty { body = "Reminder: \(tail)" }
            }
            return await notify(after: seconds, title: "Yahya", body: body, success: "I will remind you in \(Self.englishDuration(seconds)).")
        }
        if text.contains("timer") {
            guard let seconds = delay(in: text) else {
                return JarvisReply(text: "For what time should I set the timer? For example: «Yahya, timer for 5 minutes».")
            }
            return await notify(after: seconds, title: "Timer", body: "Time is up.", success: "Timer for \(Self.englishDuration(seconds)) is set.")
        }

        return nil
    }

    private static func englishDuration(_ seconds: TimeInterval) -> String {
        let total = Int(seconds.rounded())
        if total >= 3600 && total % 3600 == 0 {
            let hours = total / 3600
            return "\(hours) \(hours == 1 ? "hour" : "hours")"
        }
        if total >= 60 && total % 60 == 0 {
            let minutes = total / 60
            return "\(minutes) \(minutes == 1 ? "minute" : "minutes")"
        }
        return "\(total) \(total == 1 ? "second" : "seconds")"
    }

    /// Переводит ответы русской ветки на английский в английском режиме общения.
    private static func translated(_ reply: JarvisReply) -> JarvisReply {
        var result = reply
        result.text = englishText(reply.text)
        if let spoken = reply.spoken { result.spoken = englishText(spoken) }
        return result
    }

    private static func englishText(_ text: String) -> String {
        let exact: [String: String] = [
            "Слушаю.": "Listening.",
            "Хорошо, отменяю встречу.": "Okay, cancelling the meeting.",
            "Кому позвонить? Скажите: «Яхья, позвони маме».": "Who should I call? Say: «Yahya, call mom».",
            "Набираю номер.": "Dialling.",
            "Нет доступа к контактам. Включите его в Настройках.": "No access to contacts. Allow it in Settings.",
            "Не получилось набрать номер.": "Could not dial the number.",
            "Не получилось посмотреть контакты.": "Could not read the contacts.",
            "Какое приложение открыть? Например: «Яхья, открой настройки».": "Which app should I open? For example: «Yahya, open settings».",
            "Открываю Настройки.": "Opening Settings.",
            "Открываю тасбих.": "Opening tasbih.",
            "Календарь недоступен.": "The calendar is not available.",
            "Напоминания недоступны.": "Reminders are not available.",
            "Не понял команду. Скажите «Яхья, что ты умеешь», и я перечислю, что могу.": "I didn't understand the command. Say «Yahya, what can you do», and I will list what I can.",
        ]
        if let value = exact[text] { return value }

        if text.hasPrefix("Открываю ") && text.hasSuffix(".") && !text.contains(" в браузере") {
            return "Opening " + String(text.dropFirst("Открываю ".count).dropLast()) + "."
        }
        if text.hasPrefix("Звоню: ") && text.hasSuffix(".") {
            return "Calling " + String(text.dropFirst("Звоню: ".count).dropLast()) + "."
        }
        if text.hasPrefix("Не нашёл контакт «") && text.hasSuffix("».") {
            return "I couldn't find the contact " + String(text.dropFirst("Не нашёл контакт «".count).dropLast(2)) + "."
        }
        if text.hasPrefix("Не нашёл приложение «"), let range = text.range(of: "».") {
            let name = String(text[text.index(text.startIndex, offsetBy: "Не нашёл приложение «".count)..<range.lowerBound])
            return "I couldn't find the app «\(name)». Try: settings, calendar, notes, maps, music, Telegram, YouTube."
        }
        if text.hasPrefix("Не получилось открыть ") && text.hasSuffix(".") {
            return "Could not open " + String(text.dropFirst("Не получилось открыть ".count).dropLast()) + "."
        }
        if text.hasPrefix("Открываю "), let range = text.range(of: " в браузере.") {
            let name = String(text[text.index(text.startIndex, offsetBy: "Открываю ".count)..<range.lowerBound])
            return "The app is not installed, opening \(name) in the browser."
        }
        if text.hasPrefix("Не получилось спросить ИИ") {
            return "Could not ask the AI. Please check the internet and the key in settings."
        }
        if text.contains("Свободные вопросы мне пока недоступны") {
            return "Free-form questions need an AI key. Say «what can you do» to see the built-in commands."
        }
        return text
    }

    // MARK: - Dua screen

    private func duasScreenReply(_ text: String) -> JarvisReply? {
        let words = text.split(separator: " ").map(String.init)
        let mentions = words.contains("дуа") || words.contains("дұға")
            || words.contains("dua") || words.contains("duas") || words.contains("duo")
        guard mentions else { return nil }
        let asks = text.contains("откр") || text.contains("покаж") || text.contains("экран")
            || text.hasPrefix("дуа") || text.hasPrefix("дұға")
            || text.hasPrefix("dua") || text.hasPrefix("duo")
        guard asks else { return nil }
        return JarvisReply(
            text: Lang.tr("Открываю дуа.", "Дұғаны ашамын.", "Duolarni ochaman."),
            showDuasScreen: true
        )
    }

    // MARK: - Tasbih screen

    private func tasbihScreenReply(_ text: String) -> JarvisReply? {
        guard text.contains("тасбих") else { return nil }
        let asks = text.contains("откр") || text.contains("покаж") || text.contains("экран") || text.hasPrefix("тасбих")
        guard asks else { return nil }
        return JarvisReply(
            text: Lang.tr("Открываю тасбих.", "Тасбихті ашамын.", "Tasbihni ochaman."),
            showTasbihScreen: true
        )
    }

    // MARK: - Favorites screen

    private func favoritesScreenReply(_ text: String) -> JarvisReply? {
        guard text.contains("избранн") else { return nil }
        let asks = text.hasPrefix("открой") || text.hasPrefix("покажи") || text.hasPrefix("экран")
            || text.contains("список избранн") || text.contains("избранные хадисы") || text.contains("избранное")
        guard asks else { return nil }
        // «прочитай избранное» — это чтение вслух, его обрабатывает другая команда.
        if text.contains("прочитай") || text.contains("прочти") || text.contains("зачитай") || text.contains("озвучь") {
            return nil
        }
        return JarvisReply(
            text: Lang.tr("Открываю избранное.", "Таңдаулыларды ашамын.", "Tanlanganlarni ochaman."),
            showFavoritesScreen: true
        )
    }

    // MARK: - Favorite hadith aloud

    /// Какой избранный хадис читать следующим.
    private var favoriteReadIndex = 0

    /// «Прочитай избранное» — читает первый избранный хадис,
    /// повторная команда — следующий.
    private func favoriteHadithReply(_ text: String) -> JarvisReply? {
        guard text.contains("избранн") else { return nil }
        let asks = text.contains("прочитай") || text.contains("прочти") || text.contains("зачитай")
            || text.contains("озвучь") || text.contains("почитай") || text.contains("read")
        guard asks else { return nil }

        let all = HadithStore.load()
        let favorites = FavoritesStore.shared.favorites
        let ordered = all.filter { favorites.contains($0) } + favorites.subtracting(all).sorted()

        guard !ordered.isEmpty else {
            return JarvisReply(text: Lang.tr(
                "В избранном пока пусто. Отметьте хадис сердечком, и я прочитаю его вслух.",
                "Таңдаулылар әзірге бос. Хадисті жүрекшемен белгілеңіз, мен оны дауыстап оқимын.",
                "Tanlanganlar hozircha boʻsh. Hadisni yurakcha bilan belgilang, men uni ovoz chiqarib oʻqiyman."
            ))
        }

        if favoriteReadIndex >= ordered.count {
            favoriteReadIndex = 0
        }
        let hadith = ordered[favoriteReadIndex]
        favoriteReadIndex += 1

        return JarvisReply(
            text: Lang.tr("Избранный хадис", "Таңдаулы хадис", "Tanlangan hadis"),
            spoken: "Хадис из «\(hadithSource(hadith))»: \(hadith)",
            hadithText: hadith
        )
    }

    // MARK: - Hadith of the day

    private func hadithReply(_ text: String) -> JarvisReply? {
        guard text.contains("хадис") || text.contains("hadith") else { return nil }

        // «открой хадисы», «список хадисов» — экран всех хадисов.
        if text.contains("хадисы") || text.contains("хадисов") || text.contains("hadiths") {
            return JarvisReply(
                text: Lang.tr("Открываю хадисы.", "Хадистерді ашамын.", "Hadislarni ochaman."),
                showHadithsScreen: true
            )
        }

        guard let hadith = HadithStore.hadithOfTheDay() else {
            return JarvisReply(text: Lang.tr(
                "Хадисы пока не загружены.",
                "Хадистер әзірге жүктелмеген.",
                "Hadislar hozircha yuklanmagan."
            ))
        }
        return JarvisReply(
            text: Lang.tr("Хадис дня", "Күннің хадисі", "Kunning hadisi"),
            spoken: "Хадис из «\(hadithSource(hadith))»: \(hadith)",
            hadithText: hadith
        )
    }

    // MARK: - Prayer screen

    /// «Когда намаз» — следующий намаз и через сколько минут;
    /// «Время намаза» — все времена на сегодня.
    private func prayerTimeReply(_ text: String) async -> JarvisReply? {
        guard text.contains("намаз") else { return nil }

        let asksAll = text.contains("время намаза") || text.contains("времена намаза")
            || text.contains("расписание намаза") || text.contains("время намазов")
        let asksWhen = text.contains("когда") || text.contains("через сколько") || text.contains("во сколько")
            || text.contains("сколько осталось") || text.contains("следующий намаз") || text.contains("какой намаз")
        guard asksAll || asksWhen else { return nil }

        let service = PrayerTimesService.shared
        if service.schedule.isEmpty {
            await service.refresh()
        }
        let now = Date()

        // Назван другой город: считаем времена по его координатам и часовому
        // поясу, выбранный в настройках город не меняем.
        if let namedCity = PrayerCity.find(in: text) {
            let named = await service.namedTimes(for: namedCity)

            if text.contains("завтра") {
                guard !named.tomorrow.isEmpty else {
                    return JarvisReply(text: "Время намаза на завтра для города \(namedCity.name) пока не загружено. Проверьте интернет и попробуйте ещё раз.")
                }
                let list = named.tomorrow
                    .map { "\($0.name) — \(Self.clockText($0.date, timeZone: namedCity.timeZone))" }
                    .joined(separator: ", ")
                return JarvisReply(text: "Время намаза на завтра, \(namedCity.name): \(list).")
            }

            if asksAll {
                guard !named.today.isEmpty else {
                    return JarvisReply(text: "Время намаза в городе \(namedCity.name) пока не загружено. Проверьте интернет и попробуйте ещё раз.")
                }
                let list = named.today
                    .map { "\($0.name) — \(Self.clockText($0.date, timeZone: namedCity.timeZone))" }
                    .joined(separator: ", ")
                return JarvisReply(text: "Время намаза на сегодня, \(namedCity.name): \(list).")
            }

            guard let next = named.next else {
                return JarvisReply(text: "Время намаза в городе \(namedCity.name) пока не загружено. Проверьте интернет и попробуйте ещё раз.")
            }
            let minutes = Int((next.date.timeIntervalSince(now) / 60).rounded(.up))
            let time = Self.clockText(next.date, timeZone: namedCity.timeZone)
            if minutes <= 0 {
                return JarvisReply(text: "Сейчас время намаза «\(next.name)» в \(namedCity.name).")
            }
            return JarvisReply(
                text: "Следующий намаз в \(namedCity.name) — «\(next.name)», через \(minutes) \(Self.plural(minutes, "минуту", "минуты", "минут")) (в \(time))."
            )
        }

        // «Время намаза на завтра» — все времена на завтра.
        if text.contains("завтра") {
            let times = service.tomorrowTimes
            guard !times.isEmpty else {
                return JarvisReply(text: "Время намаза на завтра пока не загружено. Проверьте интернет и попробуйте ещё раз.")
            }
            let list = times
                .map { "\($0.name) — \(Self.clockText($0.date, timeZone: service.timeZone))" }
                .joined(separator: ", ")
            return JarvisReply(text: "Время намаза на завтра, \(service.cityName): \(list).")
        }

        if asksAll {
            let times = service.todayTimes
            guard !times.isEmpty else {
                return JarvisReply(text: "Время намаза на сегодня пока не загружено. Проверьте интернет и попробуйте ещё раз.")
            }
            let list = times
                .map { "\($0.name) — \(Self.clockText($0.date, timeZone: service.timeZone))" }
                .joined(separator: ", ")
            return JarvisReply(text: "Время намаза на сегодня, \(service.cityName): \(list).")
        }

        guard let next = service.nextPrayer(after: now) else {
            return JarvisReply(text: "Время намаза пока не загружено. Проверьте интернет и попробуйте ещё раз.")
        }
        let minutes = Int((next.date.timeIntervalSince(now) / 60).rounded(.up))
        if minutes <= 0 {
            return JarvisReply(text: "Сейчас время намаза «\(next.name)».")
        }
        return JarvisReply(
            text: "Следующий намаз — «\(next.name)», через \(minutes) \(Self.plural(minutes, "минуту", "минуты", "минут"))."
        )
    }

    private static func clockText(_ date: Date, timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.timeZone = timeZone
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    private func prayerScreenReply(_ text: String) -> JarvisReply? {
        guard text.contains("намаз") else { return nil }
        let asks = text.hasPrefix("открой")
            || text.hasPrefix("покажи")
            || text.hasPrefix("экран")
            || text.hasPrefix("запусти")
            || text.contains("экран намаза")
        guard asks else { return nil }
        return JarvisReply(text: "Открываю экран намаза.", showPrayerScreen: true)
    }

    // MARK: - Smart home

    private func homeReply(_ text: String) async -> JarvisReply? {
        // Scenes: «запусти сцену Домой», «включи сцену Ночь», «какие сцены».
        if (text.contains("сцен") && !text.contains("сценари")) || text.contains("scene") {
            if text.contains("какие") || text.contains("список") || text.contains("покажи") || text.contains("назови") || text.contains("что за") {
                return JarvisReply(text: await HomeKitService.shared.runScene(named: ""))
            }
            let name = rest(after: [
                "запусти сцену", "включи сцену", "выполни сцену", "активируй сцену",
                "запусти", "включи", "выполни", "активируй", "сцену", "сцена", "сцены", "сцен", "scene", "пожалуйста",
            ], in: text)
            return JarvisReply(text: await HomeKitService.shared.runScene(named: name))
        }

        // Power commands: «включи свет на кухне», «выключи всё».
        let onPrefixes = ["включи ", "включить ", "зажги ", "зажгите ", "turn on ", "switch on "]
        let offPrefixes = ["выключи ", "выключить ", "отключи ", "отключить ", "погаси ", "выключай ", "turn off ", "switch off "]

        var power: Bool?
        var query = ""
        if let prefix = onPrefixes.first(where: { text.hasPrefix($0) }) {
            power = true
            query = String(text.dropFirst(prefix.count))
        } else if let prefix = offPrefixes.first(where: { text.hasPrefix($0) }) {
            power = false
            query = String(text.dropFirst(prefix.count))
        }

        // Listing devices: «какие устройства дома», «покажи устройства».
        let asksToList = text.contains("устройств") || text.contains("умном доме") || text.contains("умный дом") || text.contains("device")
        let listWords = ["какие", "список", "покажи", "назови", "что есть", "что у меня", "доступн", "list"]
        if asksToList && listWords.contains(where: { text.contains($0) }) {
            return JarvisReply(text: await HomeKitService.shared.listDevices())
        }

        guard let power else { return nil }

        // Words that belong to other helpers, not to the home.
        let excluded = [
            "музык", "песн", "радио", "вайфай", "вай файл", "вай-фай", "wifi", "wi-fi", "блютус", "bluetooth",
            "интернет", "авиареж", "экран", "фонар", "таймер", "напомин", "камер", "калькулятор", "будильник",
        ]
        if excluded.contains(where: { query.contains($0) }) {
            return nil
        }

        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            let verb = power ? "включить" : "выключить"
            return JarvisReply(text: "Что \(verb)? Скажите, например: «включи свет на кухне» или «выключи всё».")
        }

        return JarvisReply(text: await HomeKitService.shared.setPower(power, query: trimmed))
    }

    // MARK: - Messages

    private func messageReply(_ text: String) async -> JarvisReply? {
        let prefixes = [
            "отправь сообщение ", "отправь смс ", "скинь сообщение ", "send message ",
            "напиши ", "написать ", "отправь ", "text ",
        ]
        guard let prefix = prefixes.first(where: { text.hasPrefix($0) }) else { return nil }

        let rest = String(text.dropFirst(prefix.count)).trimmingCharacters(in: .whitespaces)
        let tokens = rest.split(separator: " ").map(String.init)
        guard !tokens.isEmpty else {
            return JarvisReply(text: "Кому написать? Скажите: «напиши маме, что буду поздно».")
        }

        let nameTokens: [String]
        let bodyTokens: [String]
        if let separator = tokens.firstIndex(where: { $0 == "что" || $0 == "чтобы" }) {
            nameTokens = Array(tokens[..<separator])
            bodyTokens = Array(tokens[(separator + 1)...])
        } else if tokens.count >= 2 {
            nameTokens = [tokens[0]]
            bodyTokens = Array(tokens[1...])
        } else {
            nameTokens = tokens
            bodyTokens = []
        }

        let name = nameTokens.joined(separator: " ")
        guard !name.isEmpty else {
            return JarvisReply(text: "Кому написать? Скажите: «напиши маме, что буду поздно».")
        }
        guard !bodyTokens.isEmpty else {
            return JarvisReply(text: "Что написать \(name)? Скажите: «напиши \(name), что буду поздно».")
        }

        let body = capitalized(bodyTokens.joined(separator: " "))

        do {
            guard let match = try await ContactLookup.find(name: name) else {
                return JarvisReply(text: "Не нашёл контакт «\(name)» в контактах.")
            }
            return JarvisReply(
                text: "Открываю сообщение для \(match.name): «\(body)». Осталось нажать «Отправить».",
                messageDraft: MessageDraft(recipients: [match.phone], body: body)
            )
        } catch {
            return JarvisReply(text: error.localizedDescription)
        }
    }

    private func capitalized(_ text: String) -> String {
        guard let first = text.first else { return text }
        return String(first).uppercased() + text.dropFirst()
    }

    // MARK: - Meetings in the calendar

    private static let yesWords: Set<String> = [
        "да", "давай", "конечно", "подтверждаю", "подтвердить", "сохрани", "сохранить",
        "добавь", "добавить", "ок", "окей", "хорошо", "согласен", "согласна", "yes", "sure",
    ]

    private static let noWords: Set<String> = [
        "нет", "не", "надо", "отмена", "отмени", "отменить", "стоп", "no", "cancel", "отбой",
    ]

    private func isConfirmation(_ text: String) -> Bool {
        let words = text.split(separator: " ").map(String.init)
        return !words.isEmpty && words.allSatisfy { Self.yesWords.contains($0) }
    }

    private func isCancellation(_ text: String) -> Bool {
        let words = text.split(separator: " ").map(String.init)
        return !words.isEmpty && words.allSatisfy { Self.noWords.contains($0) }
    }

    private func eventReply(_ raw: String) async -> JarvisReply? {
        guard EventParser.looksLikeEventCommand(raw) else { return nil }
        guard let draft = EventParser.parse(raw) else {
            return JarvisReply(text: "Не понял, когда поставить встречу. Скажите, например: «встреча с Анной завтра в три».")
        }
        guard !draft.title.isEmpty else {
            return JarvisReply(text: "Как назвать встречу? Например: «встреча с Анной завтра в три».")
        }

        pendingEvent = draft
        let when = datePhrase(draft.start)
        return JarvisReply(
            text: "Создать встречу?",
            spoken: "Создать встречу «\(draft.title)» \(when)? Скажите «да» или «нет».",
            eventDraft: draft
        )
    }

    private func saveEvent(_ draft: CalendarEventDraft) async -> JarvisReply {
        let store = EKEventStore()
        do {
            let granted = try await store.requestFullAccessToEvents()
            guard granted else {
                return JarvisReply(text: "Не получилось сохранить: нет доступа к календарю. Включите его в Настройках.")
            }
            guard let calendar = store.defaultCalendarForNewEvents else {
                return JarvisReply(text: "Не нашёл календарь для новых событий.")
            }
            let event = EKEvent(eventStore: store)
            event.title = draft.title
            event.startDate = draft.start
            event.endDate = draft.end
            event.calendar = calendar
            try store.save(event, span: .thisEvent, commit: true)
            return JarvisReply(text: "Готово! Записал в календарь: \(draft.title), \(datePhrase(draft.start)).")
        } catch {
            return JarvisReply(text: "Не получилось сохранить встречу в календарь.")
        }
    }

    /// «сегодня в 15:00», «завтра в 15:00» or «5 июня, пятница в 15:00».
    private func datePhrase(_ date: Date) -> String {
        let calendar = Calendar.current
        let timeFormatter = DateFormatter()
        timeFormatter.locale = Locale(identifier: "ru_RU")
        timeFormatter.dateFormat = "HH:mm"
        let time = timeFormatter.string(from: date)

        let now = Date()
        let dayStart = calendar.startOfDay(for: now)
        if calendar.isDate(date, inSameDayAs: dayStart) {
            return "сегодня в \(time)"
        }
        if let tomorrow = calendar.date(byAdding: .day, value: 1, to: dayStart),
           calendar.isDate(date, inSameDayAs: tomorrow) {
            return "завтра в \(time)"
        }
        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale(identifier: "ru_RU")
        dateFormatter.dateFormat = "d MMMM, EEEE"
        return "\(dateFormatter.string(from: date)) в \(time)"
    }

    // MARK: - Free-form questions

    /// Anything that is not a built-in command goes to the language model,
    /// when smart replies are on and a key is in the keychain.
    private func freeform(_ text: String, smartReplies: Bool) async -> JarvisReply {
        let hint = "Не понял команду. Скажите «Яхья, что ты умеешь», и я перечислю, что могу."
        guard smartReplies else {
            return JarvisReply(text: hint)
        }
        guard ApiKeyManager.shared.has(key: JarvisAI.keyName) else {
            return JarvisReply(
                text: "Свободные вопросы мне пока недоступны: не задан ключ ИИ. А пока скажите «что ты умеешь» — перечислю встроенные команды."
            )
        }
        do {
            let answer = try await JarvisAI.shared.answer(question: text)
            return JarvisReply(text: answer)
        } catch {
            return JarvisReply(
                text: "Не получилось спросить ИИ: \(error.localizedDescription) Проверьте интернет и ключ в настройках."
            )
        }
    }

    // MARK: - Weather and morning briefing

    private func isWeatherRequest(_ text: String) -> Bool {
        text.contains("погод") || text.contains("weather")
    }

    /// «Погода на неделю» — карточка с прогнозом на 7 дней для выбранного
    /// города; вслух — коротко на завтра и послезавтра.
    private func weekWeatherReply(_ text: String) async -> JarvisReply? {
        let asksWeather = text.contains("погод") || text.contains("прогноз") || text.contains("forecast")
        let asksWeek = text.contains("недел") || text.contains("7 дней") || text.contains("семь дней")
            || text.contains("week")
        guard asksWeather, asksWeek else { return nil }

        let city = PrayerCity.find(in: text) ?? PrayerTimesService.shared.city
        do {
            let days = try await WeatherService.shared.weekForecast(for: city)
            guard let first = days.first else {
                return JarvisReply(text: "Не получилось узнать прогноз. Попробуйте ещё раз.")
            }
            _ = first

            var spoken = "Прогноз для \(city.name)."
            if days.count > 1 {
                spoken += " Завтра \(days[1].condition), от \(degrees(days[1].low)) до \(degrees(days[1].high))."
            }
            if days.count > 2 {
                spoken += " Послезавтра \(days[2].condition), от \(degrees(days[2].low)) до \(degrees(days[2].high))."
            }

            return JarvisReply(
                text: "Прогноз на неделю — \(city.name)",
                spoken: spoken,
                forecastDays: days
            )
        } catch let error as WeatherError {
            return JarvisReply(text: "Не получилось узнать прогноз: \(error.localizedDescription).")
        } catch {
            return JarvisReply(text: "Не получилось узнать прогноз. Проверьте интернет и попробуйте ещё раз.")
        }
    }

    private func isMorningGreeting(_ text: String) -> Bool {
        text.contains("доброе утро")
    }

    private func weatherReply(_ text: String = "") async -> JarvisReply {
        do {
            let snapshot: WeatherSnapshot
            if let city = PrayerCity.find(in: text) {
                snapshot = try await WeatherService.shared.currentWeather(for: city)
            } else {
                snapshot = try await WeatherService.shared.currentAndForecast()
            }
            return JarvisReply(text: weatherSentence(snapshot))
        } catch let error as WeatherError {
            return JarvisReply(text: "Не получилось узнать погоду: \(error.localizedDescription).")
        } catch {
            return JarvisReply(text: "Не получилось узнать погоду. Проверьте интернет и попробуйте ещё раз.")
        }
    }

    private func weatherSentence(_ snapshot: WeatherSnapshot) -> String {
        let place = snapshot.place.map { " в \($0)" } ?? ""
        var parts: [String] = []
        parts.append("Сейчас\(place) \(snapshot.condition), \(degrees(snapshot.temperature)), ощущается как \(degrees(snapshot.apparent)).")
        parts.append("Сегодня от \(degrees(snapshot.todayLow)) до \(degrees(snapshot.todayHigh)).")
        if let condition = snapshot.tomorrowCondition,
           let low = snapshot.tomorrowLow,
           let high = snapshot.tomorrowHigh {
            parts.append("Завтра \(condition), от \(degrees(low)) до \(degrees(high)).")
        }
        return parts.joined(separator: " ")
    }

    private func degrees(_ value: Double) -> String {
        "\(Int(value.rounded()))°"
    }

    private func briefing() async -> JarvisReply {
        var parts: [String] = ["Ассаламу алейкум! Доброе утро."]

        do {
            let snapshot = try await WeatherService.shared.currentAndForecast()
            parts.append(weatherSentence(snapshot))
        } catch let error as WeatherError {
            parts.append("Погоду узнать не удалось: \(error.localizedDescription).")
        } catch {
            parts.append("Погоду узнать не удалось — проверьте интернет.")
        }

        parts.append(await calendarSentence())
        parts.append(await remindersSentence())
        return JarvisReply(text: parts.joined(separator: " "))
    }

    private func calendarSentence() async -> String {
        let store = EKEventStore()
        do {
            let granted = try await store.requestFullAccessToEvents()
            guard granted else { return "Календарь недоступен." }

            let now = Date()
            guard let dayEnd = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: now)) else {
                return "Календарь недоступен."
            }

            let events = store.events(matching: store.predicateForEvents(withStart: now, end: dayEnd, calendars: nil))
                .filter { $0.endDate > now }
                .sorted { $0.startDate < $1.startDate }

            guard let first = events.first else {
                return "Событий в календаре на сегодня больше нет."
            }
            let title = first.title ?? "без названия"
            if first.isAllDay {
                return "Первое событие — \(title), весь день."
            }
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "ru_RU")
            formatter.dateFormat = "HH:mm"
            return "Первое событие — \(title) в \(formatter.string(from: first.startDate))."
        } catch {
            return "Календарь недоступен."
        }
    }

    private func remindersSentence() async -> String {
        let store = EKEventStore()
        do {
            let granted = try await store.requestFullAccessToReminders()
            guard granted else { return "Напоминания недоступны." }

            let dayStart = Calendar.current.startOfDay(for: Date())
            guard let dayEnd = Calendar.current.date(byAdding: .day, value: 1, to: dayStart) else {
                return "Напоминания недоступны."
            }
            let predicate = store.predicateForIncompleteReminders(withDueDateStarting: dayStart, ending: dayEnd, calendars: nil)
            let count = await withCheckedContinuation { (continuation: CheckedContinuation<Int, Never>) in
                store.fetchReminders(matching: predicate) { reminders in
                    continuation.resume(returning: reminders?.count ?? 0)
                }
            }

            if count == 0 {
                return "Напоминаний на сегодня нет."
            }
            return "На сегодня \(count) \(Self.plural(count, "напоминание", "напоминания", "напоминаний"))."
        } catch {
            return "Напоминания недоступны."
        }
    }

    // MARK: - Small talk

    private func smallTalk(_ text: String) -> JarvisReply? {
        if text.contains("кто ты") || text.contains("как тебя зовут") || text.contains("who are you") {
            return JarvisReply(text: "Я Яхья — твой мусульманский голосовой помощник. Напоминаю о намазе по времени Назрани, присылаю хадисы из «Сахих аль-Бухари» и помогаю с телефоном.")
        }
        if text.contains("что ты умеешь") || text.contains("помощь") || text.contains("команды") || text.contains("help") {
            return JarvisReply(
                text: Lang.tr("Открываю помощь.", "Көмекті ашамын.", "Yordamni ochaman."),
                showHelpScreen: true
            )
        }
        if text.contains("алейкум") || text.contains("ассалам") || text.contains("асалам") || text.contains("ассалом")
            || text.contains("ассалям") || text.contains("салам") && text.split(separator: " ").count <= 3 {
            return JarvisReply(text: "Ва алейкум ассалам ва рахматуллах!")
        }
        if text == "привет" || text.hasPrefix("привет") || text.hasPrefix("здравствуй") || text == "hello" || text.hasPrefix("hello") {
            return JarvisReply(text: "Ассаламу алейкум! Все системы в норме.")
        }
        if text.contains("добрый вечер") || text.contains("доброй ночи") {
            return JarvisReply(text: "Добрый вечер! Готов к работе.")
        }
        if text.contains("спасибо") || text.contains("благодарю") || text.contains("thanks") {
            return JarvisReply(text: "Алхамдулиллях. Всегда рад помочь.")
        }
        if text.contains("как дела") || text.contains("как ты") || text.contains("how are you") {
            return JarvisReply(text: "Алхамдулиллях, всё в порядке. Спасибо, что спросил.")
        }
        if text.contains("пока") && text.split(separator: " ").count <= 3 {
            return JarvisReply(text: "Всегда рад помочь. Зови по имени — Яхья.")
        }
        return nil
    }

    // MARK: - Clock and battery

    private func clock(_ text: String) -> JarvisReply? {
        if text.contains("который час") || text.contains("сколько времени") || text.contains("время") && text.split(separator: " ").count <= 2 || text.contains("what time") {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "ru_RU")
            formatter.dateFormat = "HH:mm"
            return JarvisReply(text: "Сейчас \(formatter.string(from: Date())).")
        }
        if text.contains("какое число") || text.contains("какая дата") || text.contains("какой сегодня день") || text.contains("какой день недели") || text.contains("date") {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "ru_RU")
            formatter.dateFormat = "EEEE, d MMMM"
            return JarvisReply(text: "Сегодня \(formatter.string(from: Date())).")
        }
        return nil
    }

    private func battery(_ text: String) -> JarvisReply? {
        guard text.contains("заряд") || text.contains("батаре") || text.contains("battery") else { return nil }
        UIDevice.current.isBatteryMonitoringEnabled = true
        let level = UIDevice.current.batteryLevel
        if level < 0 {
            return JarvisReply(text: "Уровень батареи сейчас не определён.")
        }
        let percent = Int((level * 100).rounded())
        let state: String
        switch UIDevice.current.batteryState {
        case .charging: state = " Телефон заряжается."
        case .full: state = " Батарея полная."
        default: state = ""
        }
        return JarvisReply(text: "Заряд батареи \(percent) процентов.\(state)")
    }

    // MARK: - Flashlight

    private func flashlight(_ text: String) async -> JarvisReply? {
        guard text.contains("фонарик") || text.contains("фонарь") || text.contains("flashlight") || text.contains("torch") else { return nil }
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else {
            return JarvisReply(text: "Фонарик недоступен на этом устройстве.")
        }

        let wantsOff = text.contains("выключ") || text.contains("погас") || text.contains("off")
        let wantsOn = text.contains("включ") || text.contains("on")

        do {
            try device.lockForConfiguration()
            defer { device.unlockForConfiguration() }
            let turnOn = wantsOff ? false : (wantsOn ? true : device.torchMode != .on)
            if turnOn {
                try device.setTorchModeOn(level: 1.0)
            } else {
                device.torchMode = .off
            }
            return JarvisReply(text: turnOn ? "Фонарик включён." : "Фонарик выключен.")
        } catch {
            return JarvisReply(text: "Не получилось переключить фонарик.")
        }
    }

    // MARK: - Screen brightness

    private func brightness(_ text: String) -> JarvisReply? {
        guard text.contains("яркост") || text.contains("brightness") else { return nil }

        let screen = UIScreen.main
        var value = screen.brightness
        if text.contains("максимум") || text.contains("ярче всего") {
            value = 1.0
        } else if text.contains("минимум") || text.contains("темнее всего") {
            value = 0.0
        } else if text.contains("ярче") || text.contains("громче") || text.contains("увелич") || text.contains("больше") || text.contains("up") {
            value = min(1.0, value + 0.2)
        } else if text.contains("тускл") || text.contains("тише") || text.contains("уменьш") || text.contains("меньше") || text.contains("down") {
            value = max(0.0, value - 0.2)
        } else if let number = number(in: text) {
            value = min(max(number / 100.0, 0.0), 1.0)
        } else {
            return JarvisReply(text: "Скажите, например: «яркость ярче» или «яркость пятьдесят процентов».")
        }

        screen.brightness = value
        return JarvisReply(text: "Яркость \(Int((value * 100).rounded())) процентов.")
    }

    // MARK: - Reminders

    private func reminder(_ text: String) async -> JarvisReply? {
        guard text.contains("напомни") || text.contains("напоминание") || text.contains("запомни") || text.contains("remind") else { return nil }

        // "напомни через 5 минут ..." — a notification after a delay.
        if text.contains("через") {
            return await delayedReminder(text)
        }

        let title = rest(after: ["напомни", "напоминание", "запомни", "remind", "мне", "что", "надо", "нужно", "о том что"], in: text)
        guard !title.isEmpty else {
            return JarvisReply(text: "Что напомнить? Скажите: «Яхья, напомни позвонить маме».")
        }

        let store = EKEventStore()
        do {
            let granted = try await store.requestFullAccessToReminders()
            guard granted else {
                return JarvisReply(text: "Нет доступа к напоминаниям. Включите его в Настройках.")
            }
            guard let calendar = store.defaultCalendarForNewReminders() else {
                return JarvisReply(text: "Не нашёл список напоминаний на телефоне.")
            }
            let newReminder = EKReminder(eventStore: store)
            newReminder.title = title
            newReminder.calendar = calendar
            try store.save(newReminder, commit: true)
            return JarvisReply(text: "Записал в напоминания: \(title).")
        } catch {
            return JarvisReply(text: "Не получилось сохранить напоминание.")
        }
    }

    private func delayedReminder(_ text: String) async -> JarvisReply {
        guard let delay = delay(in: text) else {
            return JarvisReply(text: "На сколько напомнить? Например: «напомни через десять минут позвонить».")
        }
        let body = rest(after: ["напомни", "напомнить", "remind", "мне"], in: text)
        let cleanedBody = body.isEmpty ? "Напоминаю" : body
        return await notify(after: delay, title: "Яхья", body: cleanedBody, success: "Напомню через \(Self.durationText(delay)).")
    }

    // MARK: - Timer

    private func timer(_ text: String) async -> JarvisReply? {
        guard text.contains("таймер") || text.contains("timer") else { return nil }
        guard let delay = delay(in: text) else {
            return JarvisReply(text: "На какое время поставить таймер? Например: «таймер на пять минут».")
        }
        return await notify(after: delay, title: "Таймер", body: "Время вышло.", success: "Таймер на \(Self.durationText(delay)) запущен.")
    }

    private func notify(after seconds: TimeInterval, title: String, body: String, success: String) async -> JarvisReply {
        let center = UNUserNotificationCenter.current()
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            guard granted else {
                return JarvisReply(text: "Нет доступа к уведомлениям. Включите его в Настройках.")
            }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, seconds), repeats: false)
            let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)
            try await center.add(request)
            return JarvisReply(text: success)
        } catch {
            return JarvisReply(text: "Не получилось создать уведомление.")
        }
    }

    // MARK: - Calls

    private func call(_ text: String) async -> JarvisReply? {
        let isCall = text.hasPrefix("позвони") || text.hasPrefix("набери") || text.hasPrefix("call")
        guard isCall else { return nil }

        let target = rest(after: ["позвони", "набери", "call", "номеру", "номер", "контакту"], in: text)
        guard !target.isEmpty else {
            return JarvisReply(text: "Кому позвонить? Скажите: «Яхья, позвони маме».")
        }

        // A phone number, written in digits.
        let digits = text.filter { $0.isNumber }
        if digits.count >= 3 {
            guard let url = URL(string: "tel://\(digits)") else {
                return JarvisReply(text: "Не получилось набрать номер.")
            }
            await open(url)
            return JarvisReply(text: "Набираю номер.")
        }

        // A contact, looked up by name.
        let store = CNContactStore()
        let granted = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            store.requestAccess(for: .contacts) { ok, _ in
                continuation.resume(returning: ok)
            }
        }
        guard granted else {
            return JarvisReply(text: "Нет доступа к контактам. Включите его в Настройках.")
        }

        let keys: [CNKeyDescriptor] = [
            CNContactGivenNameKey as CNKeyDescriptor,
            CNContactFamilyNameKey as CNKeyDescriptor,
            CNContactPhoneNumbersKey as CNKeyDescriptor,
        ]
        let request = CNContactFetchRequest(keysToFetch: keys)
        let wanted = target.replacingOccurrences(of: " ", with: "").lowercased()
        var foundName: String?
        var foundNumber: String?

        do {
            try store.enumerateContacts(with: request) { contact, stop in
                let given = contact.givenName.lowercased()
                let family = contact.familyName.lowercased()
                let full = "\(given) \(family)".trimmingCharacters(in: .whitespaces)
                let matches = !given.isEmpty && (given == wanted || full.contains(wanted) || wanted.contains(given))
                    || (!family.isEmpty && family == wanted)
                guard matches, let phone = contact.phoneNumbers.first, foundNumber == nil else { return }
                foundName = [contact.givenName, contact.familyName].filter { !$0.isEmpty }.joined(separator: " ")
                foundNumber = phone.value.stringValue
                stop.pointee = true
            }
        } catch {
            return JarvisReply(text: "Не получилось посмотреть контакты.")
        }

        guard let number = foundNumber else {
            return JarvisReply(text: "Не нашёл контакт «\(target)».")
        }

        let dial = number.filter { "+0123456789".contains($0) }
        guard let url = URL(string: "tel://\(dial)") else {
            return JarvisReply(text: "Не получилось набрать номер.")
        }
        await open(url)
        return JarvisReply(text: "Звоню: \(foundName ?? target).")
    }

    // MARK: - Opening apps

    private struct AppTarget {
        let title: String
        let scheme: URL
        let web: URL?
    }

    private func appTargets() -> [String: AppTarget] {
        [
            "настройки": AppTarget(title: "Настройки", scheme: URL(string: UIApplication.openSettingsURLString)!, web: nil),
            "settings": AppTarget(title: "Настройки", scheme: URL(string: UIApplication.openSettingsURLString)!, web: nil),
            "календарь": AppTarget(title: "Календарь", scheme: URL(string: "calshow://")!, web: nil),
            "calendar": AppTarget(title: "Календарь", scheme: URL(string: "calshow://")!, web: nil),
            "заметки": AppTarget(title: "Заметки", scheme: URL(string: "mobilenotes://")!, web: nil),
            "notes": AppTarget(title: "Заметки", scheme: URL(string: "mobilenotes://")!, web: nil),
            "почту": AppTarget(title: "Почта", scheme: URL(string: "mailto:")!, web: nil),
            "почта": AppTarget(title: "Почта", scheme: URL(string: "mailto:")!, web: nil),
            "mail": AppTarget(title: "Почта", scheme: URL(string: "mailto:")!, web: nil),
            "сообщения": AppTarget(title: "Сообщения", scheme: URL(string: "sms://")!, web: nil),
            "смс": AppTarget(title: "Сообщения", scheme: URL(string: "sms://")!, web: nil),
            "messages": AppTarget(title: "Сообщения", scheme: URL(string: "sms://")!, web: nil),
            "музыка": AppTarget(title: "Музыка", scheme: URL(string: "music://")!, web: nil),
            "music": AppTarget(title: "Музыка", scheme: URL(string: "music://")!, web: nil),
            "карты": AppTarget(title: "Карты", scheme: URL(string: "maps://")!, web: nil),
            "maps": AppTarget(title: "Карты", scheme: URL(string: "maps://")!, web: nil),
            "фото": AppTarget(title: "Фото", scheme: URL(string: "photos-redirect://")!, web: nil),
            "photos": AppTarget(title: "Фото", scheme: URL(string: "photos-redirect://")!, web: nil),
            "телеграм": AppTarget(title: "Telegram", scheme: URL(string: "tg://")!, web: URL(string: "https://t.me")!),
            "telegram": AppTarget(title: "Telegram", scheme: URL(string: "tg://")!, web: URL(string: "https://t.me")!),
            "ватсап": AppTarget(title: "WhatsApp", scheme: URL(string: "whatsapp://")!, web: URL(string: "https://wa.me")!),
            "whatsapp": AppTarget(title: "WhatsApp", scheme: URL(string: "whatsapp://")!, web: URL(string: "https://wa.me")!),
            "ютуб": AppTarget(title: "YouTube", scheme: URL(string: "youtube://")!, web: URL(string: "https://youtube.com")!),
            "youtube": AppTarget(title: "YouTube", scheme: URL(string: "youtube://")!, web: URL(string: "https://youtube.com")!),
            "инстаграм": AppTarget(title: "Instagram", scheme: URL(string: "instagram://")!, web: URL(string: "https://instagram.com")!),
            "instagram": AppTarget(title: "Instagram", scheme: URL(string: "instagram://")!, web: URL(string: "https://instagram.com")!),
            "тикток": AppTarget(title: "TikTok", scheme: URL(string: "snssdk1233://")!, web: URL(string: "https://tiktok.com")!),
            "tiktok": AppTarget(title: "TikTok", scheme: URL(string: "snssdk1233://")!, web: URL(string: "https://tiktok.com")!),
            "вконтакте": AppTarget(title: "ВКонтакте", scheme: URL(string: "vk://")!, web: URL(string: "https://vk.com")!),
            "vk": AppTarget(title: "ВКонтакте", scheme: URL(string: "vk://")!, web: URL(string: "https://vk.com")!),
            "навигатор": AppTarget(title: "Навигатор", scheme: URL(string: "yandexnavi://")!, web: URL(string: "https://yandex.ru/maps")!),
            "яндекс навигатор": AppTarget(title: "Навигатор", scheme: URL(string: "yandexnavi://")!, web: URL(string: "https://yandex.ru/maps")!),
            "яндекс такси": AppTarget(title: "Яндекс Go", scheme: URL(string: "yandex-taxi://")!, web: URL(string: "https://taxi.yandex.ru")!),
            "такси": AppTarget(title: "Яндекс Go", scheme: URL(string: "yandex-taxi://")!, web: URL(string: "https://taxi.yandex.ru")!),
        ]
    }

    private func openApp(_ text: String) async -> JarvisReply? {
        guard text.hasPrefix("открой") || text.hasPrefix("запусти") || text.hasPrefix("open") else { return nil }

        let name = rest(after: ["открой", "запусти", "приложение", "open", "app"], in: text)
        guard !name.isEmpty else {
            return JarvisReply(text: "Какое приложение открыть? Например: «Яхья, открой настройки».")
        }

        // Switch the phone to silent? No, but "настройки" is the most useful.
        let targets = appTargets()
        if let key = targets.keys.sorted(by: { $0.count > $1.count }).first(where: { name.contains($0) }),
           let target = targets[key] {
            return await launch(target, spokenName: name)
        }

        // A website given by name, like "открой youtube.com".
        let site = siteURL(from: name)
        if let site {
            await open(site)
            return JarvisReply(text: "Открываю \(name).")
        }

        return JarvisReply(
            text: "Не нашёл приложение «\(name)». Попробуйте: настройки, календарь, заметки, карты, музыка, Telegram, YouTube. Или скажите «открой сайт ...»."
        )
    }

    private func launch(_ target: AppTarget, spokenName: String) async -> JarvisReply {
        // Settings is opened by its own URL, no canOpenURL check needed.
        if target.scheme.absoluteString == UIApplication.openSettingsURLString {
            await open(target.scheme)
            return JarvisReply(text: "Открываю Настройки.")
        }
        if UIApplication.shared.canOpenURL(target.scheme) {
            await open(target.scheme)
            return JarvisReply(text: "Открываю \(target.title).")
        }
        if let web = target.web {
            await open(web)
            return JarvisReply(text: "Приложение не установлено, открываю \(target.title) в браузере.")
        }
        return JarvisReply(text: "Не получилось открыть \(target.title).")
    }

    // MARK: - Shortcuts

    private func openShortcut(_ text: String) async -> JarvisReply? {
        guard text.contains("команду") || text.contains("сценари") || text.contains("shortcut")
            || text.hasPrefix("выполни") || text.hasPrefix("запусти ") && text.contains("команд") else { return nil }

        let name = rest(after: ["выполни", "запусти", "команду", "команда", "сценарий", "shortcut", "run", "названием", "под названием"], in: text)
        guard !name.isEmpty else {
            return JarvisReply(text: "Какую команду выполнить? Скажите: «Яхья, выполни команду Домой».")
        }

        var components = URLComponents(string: "shortcuts://run-shortcut")
        components?.queryItems = [URLQueryItem(name: "name", value: name)]
        guard let url = components?.url else {
            return JarvisReply(text: "Не получилось собрать ссылку на команду.")
        }
        await open(url)
        return JarvisReply(text: "Выполняю команду «\(name)».")
    }

    // MARK: - Web

    private func webSearch(_ text: String) async -> JarvisReply? {
        let searchPrefixes = ["найди", "поищи", "погугли", "загугли", "search", "find", "google"]
        if let prefix = searchPrefixes.first(where: { text.hasPrefix($0) }) {
            let query = rest(after: [prefix, "в интернете", "в гугле", "в Google"], in: text)
            guard !query.isEmpty else {
                return JarvisReply(text: "Что найти? Скажите: «Яхья, найди погоду на завтра».")
            }
            if let url = URL(string: "https://www.google.com/search?q=\(query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query)") {
                await open(url)
                return JarvisReply(text: "Ищу: \(query).")
            }
        }

        // "открой сайт ..." or a bare domain.
        if text.contains(".рф") || text.contains(".ру") || text.contains(".com") || text.contains(".ru") || text.contains(".org") || text.contains(".net") || text.hasPrefix("открой сайт") {
            let name = rest(after: ["открой", "сайт", "страницу", "open"], in: text)
            if let url = siteURL(from: name) {
                await open(url)
                return JarvisReply(text: "Открываю \(name).")
            }
        }
        return nil
    }

    private func siteURL(from name: String) -> URL? {
        guard !name.isEmpty else { return nil }
        let candidate = name.replacingOccurrences(of: " ", with: "")
        if candidate.contains(".") {
            let withScheme = candidate.hasPrefix("http") ? candidate : "https://\(candidate)"
            return URL(string: withScheme)
        }
        return nil
    }

    private func open(_ url: URL) async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            UIApplication.shared.open(url, options: [:]) { _ in
                continuation.resume()
            }
        }
    }

    // MARK: - Text helpers

    /// Lowercases, drops punctuation and collapses spaces.
    static func normalize(_ text: String) -> String {
        let lower = text.lowercased().replacingOccurrences(of: "ё", with: "е")
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: " ."))
        let cleaned = String(lower.unicodeScalars.filter { allowed.contains($0) }.map(Character.init))
        return cleaned.split(separator: " ").joined(separator: " ")
    }

    /// The words of `text` that are left after removing the leading
    /// keywords in `keywords`.
    private func rest(after keywords: [String], in text: String) -> String {
        var words = text.split(separator: " ").map(String.init)
        var changed = true
        while changed {
            changed = false
            if let first = words.first, keywords.contains(first) {
                words.removeFirst()
                changed = true
            }
        }
        return words.joined(separator: " ")
    }

    private func number(in text: String) -> Double? {
        guard let match = firstMatch("(\\d+(?:[.,]\\d+)?)", in: text), match.count > 1 else { return nil }
        return Double(match[1].replacingOccurrences(of: ",", with: "."))
    }

    /// Reads "через 5 минут", "на 2 часа", "10 минут" into seconds.
    private func delay(in text: String) -> TimeInterval? {
        let words: [(String, Double)] = [
            ("секунд", 1), ("сек", 1), ("second", 1),
            ("минут", 60), ("мин", 60), ("minute", 60),
            ("час", 3600), ("hour", 3600),
        ]
        let units = words.map { $0.0 }.joined(separator: "|")
        guard let match = firstMatch("(\\d+|[а-яa-z]+)\\s*(\(units))", in: text) else { return nil }
        let rawNumber = match.count > 1 ? match[1] : ""
        let rawUnit = match.count > 2 ? match[2] : ""

        let value: Double
        if let digits = Double(rawNumber) {
            value = digits
        } else if let wordValue = Self.numberWord(rawNumber) {
            value = Double(wordValue)
        } else {
            return nil
        }

        let unit = words.first(where: { rawUnit.hasPrefix($0.0) })?.1 ?? 60
        return max(1, value * unit)
    }

    private static func numberWord(_ word: String) -> Int? {
        let words: [String: Int] = [
            "один": 1, "одну": 1, "одна": 1, "два": 2, "две": 2, "три": 3, "четыре": 4, "пять": 5,
            "шесть": 6, "семь": 7, "восемь": 8, "девять": 9, "десять": 10, "пятнадцать": 15,
            "двадцать": 20, "тридцать": 30, "сорок": 40, "пятьдесят": 50, "полчаса": 30,
            "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "ten": 10, "fifteen": 15,
            "twenty": 20, "thirty": 30, "half": 30,
        ]
        return words[word]
    }

    private static func durationText(_ seconds: TimeInterval) -> String {
        let total = Int(seconds.rounded())
        if total % 3600 == 0 && total >= 3600 {
            let hours = total / 3600
            return "\(hours) \(Self.plural(hours, "час", "часа", "часов"))"
        }
        if total % 60 == 0 && total >= 60 {
            let minutes = total / 60
            return "\(minutes) \(Self.plural(minutes, "минуту", "минуты", "минут"))"
        }
        return "\(total) \(Self.plural(total, "секунду", "секунды", "секунд"))"
    }

    private static func plural(_ n: Int, _ one: String, _ few: String, _ many: String) -> String {
        let mod10 = n % 10
        let mod100 = n % 100
        if mod10 == 1 && mod100 != 11 { return one }
        if (2...4).contains(mod10) && !(12...14).contains(mod100) { return few }
        return many
    }

    private func firstMatch(_ pattern: String, in text: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: range) else { return nil }
        return (0..<match.numberOfRanges).compactMap { index in
            guard let swiftRange = Range(match.range(at: index), in: text) else { return nil }
            return String(text[swiftRange])
        }
    }
}
