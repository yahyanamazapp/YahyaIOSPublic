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
    private static let tasbihCountKey = "widget.tasbihCount"
    private static let tasbihGoalKey = "widget.tasbihGoal"
    private static let tasbihWidgetKind = "com.organizationName.Jarvis.jarviswidgetextension.tasbih"

    /// Вид виджета «Яхья» на главном экране.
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

    /// Передаёт счёт и цель тасбиха виджету и обновляет его.
    static func updateTasbih(count: Int, goal: Int) {
        guard let defaults = UserDefaults(suiteName: appGroup) else { return }
        defaults.set(count, forKey: tasbihCountKey)
        defaults.set(goal, forKey: tasbihGoalKey)
        WidgetCenter.shared.reloadTimelines(ofKind: tasbihWidgetKind)
    }

    /// Подтягивает текущие счёт и цель тасбиха из памяти приложения в общую память.
    static func syncTasbihFromApp() {
        let defaults = UserDefaults.standard
        let goal = (defaults.object(forKey: "AdamTasbihGoal") as? Int) ?? 33
        let count = defaults.integer(forKey: "AdamTasbihCount")
        updateTasbih(count: count, goal: goal)
    }

    /// Забирает счёт и цель тасбиха, если их изменили нажатием на виджет.
    /// Возвращает значения из общей памяти или nil, если их там ещё нет.
    @discardableResult
    static func pullTasbihFromWidget() -> (count: Int, goal: Int)? {
        guard let shared = UserDefaults(suiteName: appGroup),
              shared.object(forKey: tasbihCountKey) != nil else { return nil }
        let count = max(0, shared.integer(forKey: tasbihCountKey))
        let goal = max(1, (shared.object(forKey: tasbihGoalKey) as? Int) ?? 33)

        let defaults = UserDefaults.standard
        if defaults.object(forKey: "AdamTasbihCount") == nil
            || defaults.integer(forKey: "AdamTasbihCount") != count {
            defaults.set(count, forKey: "AdamTasbihCount")
        }
        if defaults.object(forKey: "AdamTasbihGoal") == nil
            || defaults.integer(forKey: "AdamTasbihGoal") != goal {
            defaults.set(goal, forKey: "AdamTasbihGoal")
        }
        return (count, goal)
    }
}
