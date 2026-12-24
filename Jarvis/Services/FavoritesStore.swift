//
//  FavoritesStore.swift
//  Jarvis
//
//  Избранные хадисы: хранятся в памяти телефона и синхронизируются через
//  iCloud, чтобы список появлялся на всех устройствах с приложением.
//

import Foundation
import Observation

@MainActor
@Observable
final class FavoritesStore {

    static let shared = FavoritesStore()
    private static let key = "AdamFavoriteHadiths"
    private static let cloudKey = "favorites"

    private(set) var favorites: Set<String>

    private let cloud = NSUbiquitousKeyValueStore.default
    private var observer: NSObjectProtocol?

    private init() {
        let local = Set(UserDefaults.standard.stringArray(forKey: Self.key) ?? [])
        _ = cloud.synchronize()
        let remote = Set(cloud.array(forKey: Self.cloudKey) as? [String] ?? [])

        // При открытии подтягиваем избранное из iCloud и сохраняем
        // объединение, чтобы отметки с других устройств появились и здесь.
        let merged = local.union(remote)
        favorites = merged
        saveLocally()
        if merged != remote {
            cloud.set(Array(merged), forKey: Self.cloudKey)
            _ = cloud.synchronize()
        }

        // Если избранное поменяли на другом устройстве — подхватываем сразу.
        observer = NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: cloud,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.pullFromCloud()
            }
        }
    }

    func isFavorite(_ hadith: String) -> Bool {
        favorites.contains(hadith)
    }

    func toggle(_ hadith: String) {
        if favorites.contains(hadith) {
            favorites.remove(hadith)
        } else {
            favorites.insert(hadith)
        }
        save()
    }

    func remove(_ hadith: String) {
        favorites.remove(hadith)
        save()
    }

    /// Добавить хадис в избранное (например, кнопкой из уведомления).
    func add(_ hadith: String) {
        guard !hadith.isEmpty, !favorites.contains(hadith) else { return }
        favorites.insert(hadith)
        save()
    }

    /// Заменить избранное целиком (например, при импорте из файла).
    func replaceAll(_ items: Set<String>) {
        favorites = items
        save()
    }

    private func pullFromCloud() {
        let remote = Set(cloud.array(forKey: Self.cloudKey) as? [String] ?? [])
        guard remote != favorites else { return }
        favorites = remote
        saveLocally()
    }

    private func save() {
        saveLocally()
        cloud.set(Array(favorites), forKey: Self.cloudKey)
        _ = cloud.synchronize()
    }

    private func saveLocally() {
        UserDefaults.standard.set(Array(favorites), forKey: Self.key)
    }
}
