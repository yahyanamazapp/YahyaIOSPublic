//
//  DuaStore.swift
//  Jarvis
//
//  Дуа из Корана и сунны: загружаются из duas.json, избранные — в памяти телефона.
//

import Foundation
import Observation

struct Dua: Identifiable, Codable, Hashable {
    let id: String
    let arabic: String
    let transcription: String?
    let translation: String
    let source: String
    let audio: String?
}

@MainActor
enum DuaStore {

    private static var cache: [Dua]?

    static func load() -> [Dua] {
        if let cache {
            return cache
        }

        var result: [Dua] = []
        if let url = Bundle.main.url(forResource: "duas", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let list = try? JSONDecoder().decode([Dua].self, from: data) {
            result = list.filter {
                !$0.id.isEmpty && !$0.arabic.isEmpty && !$0.translation.isEmpty
            }
        }
        cache = result
        return result
    }
}

@MainActor
@Observable
final class DuaFavoritesStore {

    static let shared = DuaFavoritesStore()
    private static let key = "AdamFavoriteDuas"

    private(set) var favorites: Set<String>

    private init() {
        favorites = Set(UserDefaults.standard.stringArray(forKey: Self.key) ?? [])
    }

    func isFavorite(_ id: String) -> Bool {
        favorites.contains(id)
    }

    func toggle(_ id: String) {
        if favorites.contains(id) {
            favorites.remove(id)
        } else {
            favorites.insert(id)
        }
        save()
    }

    /// Заменить избранные дуа целиком (например, при импорте из файла).
    func replaceAll(_ ids: Set<String>) {
        favorites = ids
        save()
    }

    private func save() {
        UserDefaults.standard.set(Array(favorites), forKey: Self.key)
    }
}
