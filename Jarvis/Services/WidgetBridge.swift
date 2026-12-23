//
//  WidgetBridge.swift
//  Jarvis
//
//  Делится расписанием намаза и хадисом дня с виджетом на домашнем экране
//  через общую память (App Group) и просит виджет обновиться.
//

import Foundation
import WidgetKit

enum WidgetBridge {

    private static let appGroup = "group.com.organizationName.Jarvis.shared"
    private static let prayersKey = "widget.prayers"
    private static let hadithKey = "widget.hadith"
    private static let cityKey = "widget.city"
    private static let kindKey = "widget.kind"

    /// Вид виджета «Адам» на главном экране.
    enum HomeWidgetKind: String, CaseIterable, Identifiable {
        case prayer = "prayer"
        case iftar = "iftar"
        case time = "time"

        var id: String { rawValue }
    }

    /// Выбранный вид виджета: хранится в общей памяти,
    /// виджеты сразу перечитывают его и обновляются.
    static var kind: HomeWidgetKind {
        get {
            let raw = UserDefaults(suiteName: appGroup)?.string(forKey: kindKey) ?? ""
            return HomeWidgetKind(rawValue: raw) ?? .prayer
        }
        set {
            UserDefaults(suiteName: appGroup)?.set(newValue.rawValue, forKey: kindKey)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    struct PrayerRecord: Codable {
        let name: String
        let date: TimeInterval
    }

    static func update(prayers: [PrayerTime], hadith: String?, city: String) {
        guard let defaults = UserDefaults(suiteName: appGroup) else { return }

        let records = prayers.prefix(40).map {
            PrayerRecord(name: $0.name, date: $0.date.timeIntervalSince1970)
        }
        if let data = try? JSONEncoder().encode(Array(records)) {
            defaults.set(data, forKey: prayersKey)
        }
        if let hadith {
            defaults.set(hadith, forKey: hadithKey)
        }
        defaults.set(city, forKey: cityKey)

        WidgetCenter.shared.reloadAllTimelines()
    }
}
