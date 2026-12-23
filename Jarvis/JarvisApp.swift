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
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
