//
//  DataBackup.swift
//  Jarvis
//
//  Экспорт и импорт данных в файл (как «Настройки → Данные» в Android):
//  избранные хадисы и дуа, город намаза, поправка киблы, выбранные мечети
//  по городам, переключатели уведомлений и счётчик тасбиха.
//

import Foundation
import SwiftUI
import UniformTypeIdentifiers
import WidgetKit

/// Документ для сохранения резервной копии через системный выбор файла.
struct BackupDocument: FileDocument {

    static var readableContentTypes: [UTType] { [.json] }

    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

@MainActor
enum DataBackup {

    static let fileName = "yahya-backup"

    private static let appMark = "yahya"
    private static let cityKey = "AdamPrayerCity"
    private static let qiblaKey = "qiblaCalibration"
    private static let tasbihGoalKey = "AdamTasbihGoal"
    private static let tasbihCountKey = "AdamTasbihCount"
    private static let mosquesKeyPrefix = "qiblaMosque_"
    private static let backupMosquesPrefix = "mosque_"

    /// Переключатели уведомлений и флажки: ключ в файле → ключ в памяти телефона.
    private static let flagKeys: [(backup: String, defaults: String)] = [
        ("prayer_notifications", "AdamPrayerNotificationsEnabled"),
        ("adhan_enabled", "AdamAdhanEnabled"),
        ("dua_after_adhan", "AdamDuaEnabled"),
        ("fasting_reminders", "AdamFastingRemindersEnabled"),
        ("advance_reminders", "AdamAdvancePrayerRemindersEnabled"),
        ("friday_reminders", "AdamFridayPrayerRemindersEnabled"),
        ("friday_kahf", "AdamKahfRemindersEnabled"),
        ("favorites_only_hadiths", "AdamHadithsFavoritesOnly"),
    ]

    /// Собирает резервную копию в JSON.
    static func exportData() -> Data? {
        let defaults = UserDefaults.standard
        var root: [String: Any] = [
            "app": appMark,
            "version": 1,
            "exported_at": Int(Date().timeIntervalSince1970 * 1000),
            "qibla_offset": defaults.double(forKey: qiblaKey),
            "tasbih_goal": (defaults.object(forKey: tasbihGoalKey) as? Int) ?? 33,
            "tasbih_count": defaults.integer(forKey: tasbihCountKey),
            "favorite_hadiths": FavoritesStore.shared.favorites.sorted(),
            "favorite_duas": DuaFavoritesStore.shared.favorites.sorted(),
        ]

        if let city = defaults.string(forKey: cityKey), !city.isEmpty {
            root["city"] = city
        }

        for flag in flagKeys where defaults.object(forKey: flag.defaults) != nil {
            root[flag.backup] = defaults.bool(forKey: flag.defaults)
        }

        var mosques: [String: Int] = [:]
        for (key, value) in defaults.dictionaryRepresentation() {
            guard key.hasPrefix(mosquesKeyPrefix), let index = value as? Int else { continue }
            let cityId = String(key.dropFirst(mosquesKeyPrefix.count))
            guard !cityId.isEmpty else { continue }
            mosques[backupMosquesPrefix + cityId] = index
        }
        root["mosques"] = mosques
        root["custom_mosques"] = MosqueStore.exportAll()

        return try? JSONSerialization.data(withJSONObject: root, options: [.prettyPrinted, .sortedKeys])
    }

    /// Восстанавливает данные из файла. Возвращает false, если файл не от Яхьи.
    @discardableResult
    static func importData(from data: Data) -> Bool {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              (root["app"] as? String) == appMark else { return false }

        let defaults = UserDefaults.standard

        if let city = root["city"] as? String,
           PrayerCity.all.contains(where: { $0.id == city }) {
            defaults.set(city, forKey: cityKey)
        }
        if let offset = root["qibla_offset"] as? NSNumber {
            defaults.set(offset.doubleValue, forKey: qiblaKey)
        }
        for flag in flagKeys {
            if let value = root[flag.backup] as? NSNumber {
                defaults.set(value.boolValue, forKey: flag.defaults)
            }
        }
        if let goal = root["tasbih_goal"] as? NSNumber {
            defaults.set(max(1, goal.intValue), forKey: tasbihGoalKey)
        }
        if let count = root["tasbih_count"] as? NSNumber {
            defaults.set(max(0, count.intValue), forKey: tasbihCountKey)
        }
        if let hadiths = root["favorite_hadiths"] as? [Any] {
            FavoritesStore.shared.replaceAll(strings(from: hadiths))
        }
        if let duas = root["favorite_duas"] as? [Any] {
            DuaFavoritesStore.shared.replaceAll(strings(from: duas))
        }
        if let mosques = root["mosques"] as? [String: Any] {
            for (key, value) in mosques {
                guard let index = value as? NSNumber else { continue }
                let cityId: String
                if key.hasPrefix(backupMosquesPrefix) {
                    cityId = String(key.dropFirst(backupMosquesPrefix.count))
                } else if key.hasPrefix(mosquesKeyPrefix) {
                    cityId = String(key.dropFirst(mosquesKeyPrefix.count))
                } else {
                    continue
                }
                guard !cityId.isEmpty else { continue }
                defaults.set(max(0, index.intValue), forKey: mosquesKeyPrefix + cityId)
            }
        }

        if let customMosques = root["custom_mosques"] as? [String: Any] {
            MosqueStore.importAll(customMosques)
        }

        // Применяем восстановленные настройки в работающем приложении.
        AdhanPlayer.shared.adoptSyncedSettings()
        Task { @MainActor in
            await PrayerTimesService.shared.applyImportedSettings()
        }
        WidgetBridge.updateTasbih(
            count: defaults.integer(forKey: tasbihCountKey),
            goal: (defaults.object(forKey: tasbihGoalKey) as? Int) ?? 33
        )
        WidgetCenter.shared.reloadAllTimelines()
        return true
    }

    private static func strings(from array: [Any]) -> Set<String> {
        Set(array.compactMap { ($0 as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty })
    }
}
