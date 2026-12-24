//
//  JarvisApp.swift
//  Jarvis
//

import SwiftUI
import UserNotifications

@main
struct JarvisApp: App {

    init() {
        // Делегат уведомлений ставится при запуске, чтобы кнопка «В избранное»
        // срабатывала, даже если приложение было закрыто.
        UNUserNotificationCenter.current().delegate = NotificationBanner.shared

        // Настройки синхронизируются через iCloud: при открытии
        // подтягиваем их с других устройств.
        SettingsSync.shared.start()

        // Счёт и цель тасбиха: сначала забираем то, что насчитали в виджете,
        // затем передаём актуальные значения виджету.
        WidgetBridge.pullTasbihFromWidget()
        WidgetBridge.syncTasbihFromApp()

        // Отмечаем запуск приложения в личной статистике Яхьи.
        Self.trackLaunch()
    }

    private static let trackingURLs = [
        "https://adamstats--preview.freemilk.app/api/track",
        "https://adamstats.freemilk.app/api/track",
    ]

    private static func trackLaunch(_ index: Int = 0) {
        guard index < trackingURLs.count, let url = URL(string: trackingURLs[index]) else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 8
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data("{\"platform\":\"ios\"}".utf8)
        URLSession.shared.dataTask(with: request) { _, response, error in
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if error != nil || status < 200 || status >= 300 {
                Self.trackLaunch(index + 1)
            }
        }.resume()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .task {
                    await CityLocator.shared.autoSelectIfNeeded()
                }
        }
    }
}
