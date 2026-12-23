//
//  EventParser.swift
//  Jarvis
//
//  Reads a spoken appointment like «встреча с Анной завтра в три»
//  into a title, a day and a time.
//

import Foundation

struct CalendarEventDraft {
    let title: String
    let start: Date
    let end: Date
}

enum EventParser {

    // MARK: - Intent

    /// True when the phrase looks like a request to add something to the calendar.
    static func looksLikeEventCommand(_ raw: String) -> Bool {
        let text = raw.lowercased().replacingOccurrences(of: "ё", with: "е")
        let eventWords = ["встреч", "событ", "в календар", "в календаре", "в календарь"]
        if eventWords.contains(where: { text.contains($0) }) {
            return true
        }
        let prefixes = ["создай ", "добавь ", "запланируй ", "назначь ", "запиши ", "поставь "]
        guard prefixes.contains(where: { text.hasPrefix($0) }) else { return false }
        return containsTimeMarker(text)
    }

    private static func containsTimeMarker(_ text: String) -> Bool {
        let hourWords = [
            "час", "один", "два", "две", "три", "четыре", "пять", "шесть", "семь",
            "восемь", "девять", "десять", "одиннадцать", "двенадцать", "полдень", "полночь",
        ].joined(separator: "|")
        let pattern = "(^|\\s)(в|во|к)\\s+(\\d|\(hourWords))"
        return text.range(of: pattern, options: .regularExpression) != nil
    }

    // MARK: - Parse

    static func parse(_ raw: String, now: Date = Date(), calendar: Calendar = .current) -> CalendarEventDraft? {
        let rawTokens = raw.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        guard !rawTokens.isEmpty else { return nil }
        let words = rawTokens.map { cleanWord($0) }
        var used = Set<Int>()

        // Time: «в три», «в 15:00», «в 15.00», «в 1500», «в полдень».
        var hour: Int?
        var minute = 0
        var isAfternoon = false
        var hasPeriod = false

        var index = 0
        while index < words.count {
            let word = words[index]

            if ["в", "во", "к"].contains(word), index + 1 < words.count,
               let parsed = parseTime(words, at: index + 1) {
                hour = parsed.hour
                minute = parsed.minute
                let last = index + parsed.consumed
                for i in index...last { used.insert(i) }
                let after = last + 1
                if after < words.count, let period = periodValue(words[after]) {
                    isAfternoon = period
                    hasPeriod = true
                    used.insert(after)
                    index = after
                } else {
                    index = last
                }
                index += 1
                continue
            }

            if let direct = parseDirectTime(word) {
                hour = direct.hour
                minute = direct.minute
                used.insert(index)
            }

            index += 1
        }

        // Day: «сегодня», «завтра», «в пятницу», «5 июня».
        var dayOffset: Int?
        var weekdayIndex: Int?
        var monthDay: (day: Int, month: Int)?

        index = 0
        while index < words.count {
            let word = words[index]

            if word == "сегодня" {
                dayOffset = 0
                used.insert(index)
                markPreposition(before: index, words: words, used: &used)
            } else if word == "завтра" {
                dayOffset = 1
                used.insert(index)
                markPreposition(before: index, words: words, used: &used)
            } else if word == "послезавтра" {
                dayOffset = 2
                used.insert(index)
                markPreposition(before: index, words: words, used: &used)
            } else if let weekday = weekdayValue(word) {
                weekdayIndex = weekday
                used.insert(index)
                markPreposition(before: index, words: words, used: &used)
            } else if let month = monthValue(word),
                      index > 0,
                      words[index - 1].count <= 2,
                      let day = Int(words[index - 1]),
                      (1...31).contains(day) {
                monthDay = (day, month)
                used.insert(index)
                used.insert(index - 1)
                markPreposition(before: index - 1, words: words, used: &used)
            }

            index += 1
        }

        guard let rawHour = hour else { return nil }

        var hourValue = rawHour
        if hasPeriod {
            if isAfternoon && hourValue < 12 { hourValue += 12 }
            if !isAfternoon && hourValue == 12 { hourValue = 0 }
        } else if (1...7).contains(hourValue) {
            // «в три» without «утра» or «вечера» means the afternoon.
            hourValue += 12
        }

        let startOfToday = calendar.startOfDay(for: now)
        var day: Date

        if let monthDay {
            var components = DateComponents()
            components.year = calendar.component(.year, from: now)
            components.month = monthDay.month
            components.day = monthDay.day
            components.hour = hourValue
            components.minute = minute
            components.second = 0
            var candidate = calendar.date(from: components) ?? now
            if candidate < now {
                components.year = (components.year ?? 0) + 1
                candidate = calendar.date(from: components) ?? candidate
            }
            day = calendar.startOfDay(for: candidate)
        } else if let weekdayIndex {
            var chosen = startOfToday
            for offset in 0...7 {
                guard let candidateDay = calendar.date(byAdding: .day, value: offset, to: startOfToday),
                      calendar.component(.weekday, from: candidateDay) == weekdayIndex,
                      let candidate = calendar.date(bySettingHour: hourValue, minute: minute, second: 0, of: candidateDay),
                      candidate > now else { continue }
                chosen = candidateDay
                break
            }
            day = chosen
        } else if let dayOffset {
            day = calendar.date(byAdding: .day, value: dayOffset, to: startOfToday) ?? startOfToday
        } else {
            day = startOfToday
        }

        var start = calendar.date(bySettingHour: hourValue, minute: minute, second: 0, of: day) ?? day
        if dayOffset == nil && weekdayIndex == nil && monthDay == nil && start <= now {
            start = calendar.date(byAdding: .day, value: 1, to: start) ?? start
        }
        let end = start.addingTimeInterval(60 * 60)

        return CalendarEventDraft(title: title(from: rawTokens, words: words, used: used), start: start, end: end)
    }

    // MARK: - Title

    private static let titleFillers: Set<String> = [
        "пожалуйста", "плиз", "мне", "новую", "новое", "новый", "названием",
        "под", "календарь", "календаре", "календаря",
    ]

    private static let commandPrefixes: Set<String> = [
        "создай", "добавь", "запланируй", "назначь", "запиши", "поставь", "закажи",
    ]

    private static func title(from rawTokens: [String], words: [String], used: Set<Int>) -> String {
        var tokens: [String] = []
        for (index, rawToken) in rawTokens.enumerated() where !used.contains(index) {
            let word = words[index]
            if word.isEmpty || titleFillers.contains(word) || commandPrefixes.contains(word) {
                continue
            }
            let cleaned = trimTitle(rawToken)
            if !cleaned.isEmpty {
                tokens.append(cleaned)
            }
        }

        // Drop stray prepositions left at the edges, like «в календарь».
        let edges: Set<String> = ["в", "во", "на", "и"]
        while let first = tokens.first, edges.contains(first.lowercased()) {
            tokens.removeFirst()
        }
        while let last = tokens.last, edges.contains(last.lowercased()) {
            tokens.removeLast()
        }

        guard var first = tokens.first else { return "" }
        let lowerFirst = first.lowercased()
        if lowerFirst.hasPrefix("встреч") {
            first = "Встреча"
        } else if lowerFirst.hasPrefix("событ") {
            first = "Событие"
        } else {
            first = first.prefix(1).uppercased() + first.dropFirst()
        }
        tokens[0] = first

        // Names inside the title keep their capitals: «Встреча с Анной».
        let smallWords: Set<String> = ["с", "со", "в", "во", "на", "и", "к", "ко", "для", "по", "о", "об", "от", "до", "у"]
        for index in tokens.indices.dropFirst() {
            let word = tokens[index]
            if smallWords.contains(word.lowercased()) {
                tokens[index] = word.lowercased()
            } else {
                tokens[index] = word.prefix(1).uppercased() + word.dropFirst()
            }
        }
        return tokens.joined(separator: " ")
    }

    private static func markPreposition(before index: Int, words: [String], used: inout Set<Int>) {
        guard index > 0 else { return }
        if ["в", "во", "на"].contains(words[index - 1]) {
            used.insert(index - 1)
        }
    }

    // MARK: - Time helpers

    private static let hourWords: [String: Int] = [
        "час": 1, "часа": 1, "часу": 1, "один": 1, "одна": 1, "одну": 1, "два": 2, "две": 2,
        "три": 3, "четыре": 4, "пять": 5, "шесть": 6, "семь": 7, "восемь": 8, "девять": 9,
        "десять": 10, "одиннадцать": 11, "двенадцать": 12, "тринадцать": 13, "четырнадцать": 14,
        "пятнадцать": 15, "шестнадцать": 16, "семнадцать": 17, "восемнадцать": 18,
        "девятнадцать": 19, "двадцать": 20,
    ]

    private static let minuteWords: [String: Int] = [
        "пять": 5, "десять": 10, "пятнадцать": 15, "двадцать": 20,
        "тридцать": 30, "сорок": 40, "пятьдесят": 50,
    ]

    private static func parseTime(_ words: [String], at start: Int) -> (hour: Int, minute: Int, consumed: Int)? {
        guard start < words.count else { return nil }
        let index = start
        let word = words[index]

        if word == "полдень" { return (12, 0, 1) }
        if word == "полночь" { return (0, 0, 1) }

        var hour: Int?
        var consumed = 0

        if let digits = Int(word) {
            if word.count <= 2, (0...23).contains(digits) {
                hour = digits
                consumed = 1
            } else if word.count == 3 || word.count == 4 {
                let hours = digits / 100
                let minutes = digits % 100
                if (0...23).contains(hours) && (0...59).contains(minutes) {
                    return (hours, minutes, 1)
                }
            }
        } else if let value = hourWords[word] {
            if word == "двадцать", index + 1 < words.count, let tail = smallHourWord(words[index + 1]) {
                hour = 20 + tail
                consumed = 2
            } else {
                hour = value
                consumed = 1
            }
        }

        guard let foundHour = hour else { return nil }
        var minute = 0
        var cursor = index + consumed

        if cursor < words.count, ["час", "часа", "часов"].contains(words[cursor]) {
            cursor += 1
        }

        if cursor < words.count {
            let next = words[cursor]
            if let value = minuteWords[next] {
                minute = value
                cursor += 1
            } else if next.count == 2, let value = Int(next), (0...59).contains(value) {
                minute = value
                cursor += 1
            }
            if cursor < words.count, ["минут", "минуты", "минуту", "мин"].contains(words[cursor]) {
                cursor += 1
            }
        }

        return (foundHour, minute, cursor - start)
    }

    private static func smallHourWord(_ word: String) -> Int? {
        switch word {
        case "один", "одна", "одну": return 1
        case "два", "две": return 2
        case "три": return 3
        case "четыре": return 4
        default: return nil
        }
    }

    private static func parseDirectTime(_ word: String) -> (hour: Int, minute: Int)? {
        let parts = word.split(whereSeparator: { $0 == ":" || $0 == "." })
        guard parts.count == 2, parts[0].count <= 2, parts[1].count == 2 else { return nil }
        guard let hour = Int(parts[0]), let minute = Int(parts[1]),
              (0...23).contains(hour), (0...59).contains(minute) else { return nil }
        return (hour, minute)
    }

    /// true — after noon («дня», «вечера»), false — before noon («утра», «ночи»).
    private static func periodValue(_ word: String) -> Bool? {
        switch word {
        case "утра", "утром", "ночи", "ночью": return false
        case "дня", "днем", "вечера", "вечером": return true
        default: return nil
        }
    }

    // MARK: - Day helpers

    private static func weekdayValue(_ word: String) -> Int? {
        let table: [(String, Int)] = [
            ("воскресен", 1), ("понедельник", 2), ("вторник", 3), ("сред", 4),
            ("четверг", 5), ("пятниц", 6), ("суббот", 7),
        ]
        return table.first(where: { word.hasPrefix($0.0) })?.1
    }

    private static func monthValue(_ word: String) -> Int? {
        if ["мая", "май", "мае"].contains(word) { return 5 }
        let table: [(String, Int)] = [
            ("январ", 1), ("феврал", 2), ("март", 3), ("апрел", 4), ("июн", 6), ("июл", 7),
            ("август", 8), ("сентябр", 9), ("октябр", 10), ("ноябр", 11), ("декабр", 12),
        ]
        return table.first(where: { word.hasPrefix($0.0) })?.1
    }

    // MARK: - Token helpers

    private static func cleanWord(_ token: String) -> String {
        let lower = token.lowercased().replacingOccurrences(of: "ё", with: "е")
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: ":."))
        return String(lower.unicodeScalars.filter { allowed.contains($0) }.map(Character.init))
    }

    private static func trimTitle(_ token: String) -> String {
        token.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
    }
}
