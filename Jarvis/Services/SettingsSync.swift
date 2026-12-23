//
//  SettingsSync.swift
//  Jarvis
//
//  Синхронизация настроек через iCloud: выбранный город намаза, голос,
//  язык общения, время хадисов и азан. При открытии приложения настройки
//  подтягиваются с других устройств, а изменения на этом телефоне
//  сразу сохраняются в iCloud.
//

import Foundation

@MainActor
final class SettingsSync {

    static let shared = SettingsSync()

    /// Настройки, которые хранятся в iCloud.
    enum Setting: String, CaseIterable {
        case prayerCity = "AdamPrayerCity"
        case voiceGender = "AdamVoiceGender"
        case voiceRate = "AdamVoiceRate"
        case speechLanguage = "AdamSpeechLanguage"
        case hadithSlots = "AdamHadithTimeSlots"
        case adhanEnabled = "AdamAdhanEnabled"

        var cloudKey: String {
            switch self {
            case .prayerCity: return "prayerCity"
            case .voiceGender: return "voiceGender"
            case .voiceRate: return "voiceRate"
            case .speechLanguage: return "speechLanguage"
            case .hadithSlots: return "hadithSlots"
            case .adhanEnabled: return "adhanEnabled"
            }
        }
    }

    private let defaults = UserDefaults.standard
    private let cloud = NSUbiquitousKeyValueStore.default
    private var observer: NSObjectProtocol?
    private var didStart = false

    private init() {}

    /// Вызывается при открытии приложения: подтягивает настройки из iCloud,
    /// а если их там ещё нет — сохраняет в iCloud настройки этого телефона.
    func start() {
        if !didStart {
            didStart = true
            observer = NotificationCenter.default.addObserver(
                forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
                object: cloud,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.pull(fromOtherDevice: true)
                }
            }
        }
        pull()
    }

    /// Сохраняет настройку в iCloud после изменения в приложении.
    func push(_ setting: Setting) {
        guard let value = defaults.object(forKey: setting.rawValue) else { return }
        cloud.set(value, forKey: setting.cloudKey)
        _ = cloud.synchronize()
    }

    private func pull(fromOtherDevice: Bool = false) {
        _ = cloud.synchronize()
        var changed = false

        for setting in Setting.allCases {
            let remote = cloud.object(forKey: setting.cloudKey)
            let local = defaults.object(forKey: setting.rawValue)

            if let remote {
                // Значение из iCloud свежее — переносим его в память телефона.
                if !Self.isSame(remote, local) {
                    defaults.set(remote, forKey: setting.rawValue)
                    changed = true
                }
            } else if let local {
                // В iCloud настройки ещё нет — сохраняем здешнюю.
                cloud.set(local, forKey: setting.cloudKey)
                _ = cloud.synchronize()
            }
        }

        guard fromOtherDevice, changed else { return }

        // Настройки поменяли на другом устройстве — применяем их сразу.
        AdhanPlayer.shared.adoptSyncedSettings()
        Task { @MainActor in
            await PrayerTimesService.shared.adoptSyncedSettings()
        }
    }

    private static func isSame(_ lhs: Any?, _ rhs: Any?) -> Bool {
        switch (lhs, rhs) {
        case (nil, nil):
            return true
        case let (a as NSNumber, b as NSNumber):
            return a == b
        case let (a as String, b as String):
            return a == b
        case let (a as Data, b as Data):
            return a == b
        case let (a as [Any], b as [Any]):
            return (a as NSArray) == (b as NSArray)
        case let (a as [String: Any], b as [String: Any]):
            return (a as NSDictionary) == (b as NSDictionary)
        default:
            return false
        }
    }
}
