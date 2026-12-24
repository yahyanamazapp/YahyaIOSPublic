//
//  MosqueStore.swift
//  Jarvis
//
//  Свои мечети пользователя (добавляются в «Кибле» с названием и адресом).
//

import Foundation

enum MosqueStore {

    private static let prefix = "custom_mosques_"
    private static let remoteKey = "mosques_remote_json"
    private static let remoteURL = URL(
        string: "https://raw.githubusercontent.com/z55v7rw2gf-debug/AdamAndroidAPK/main/mosques.json"
    )!

    static func refreshRemote() async {
        guard let (data, _) = try? await URLSession.shared.data(from: remoteURL),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        _ = root
        UserDefaults.standard.set(data, forKey: remoteKey)
    }

    static func builtIn(for cityId: String) -> [CentralMosqueInfo] {
        var result = QiblaInfo.mosques(for: cityId)
        if let data = UserDefaults.standard.data(forKey: remoteKey),
           let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let raw = root[cityId] as? [[String: Any]] {
            for item in raw {
                guard let name = item["name"] as? String, !name.isEmpty else { continue }
                let address = item["address"] as? String ?? ""
                if !result.contains(where: { $0.name == name && $0.address == address }) {
                    result.append(CentralMosqueInfo(name: name, address: address))
                }
            }
        }
        return result
    }

    static func custom(for cityId: String) -> [CentralMosqueInfo] {
        guard let data = UserDefaults.standard.data(forKey: prefix + cityId),
              let list = try? JSONDecoder().decode([StoredMosque].self, from: data) else {
            return []
        }
        return list.map { CentralMosqueInfo(name: $0.name, address: $0.address) }
    }

    static func add(cityId: String, name: String, address: String) {
        var list = stored(cityId: cityId)
        list.append(StoredMosque(name: name, address: address))
        save(cityId: cityId, list: list)
    }

    static func remove(cityId: String, mosque: CentralMosqueInfo) {
        var list = stored(cityId: cityId)
        guard let index = list.firstIndex(where: { $0.name == mosque.name && $0.address == mosque.address }) else { return }
        list.remove(at: index)
        save(cityId: cityId, list: list)
    }

    static func all(for cityId: String) -> [CentralMosqueInfo] {
        builtIn(for: cityId) + custom(for: cityId)
    }

    static func exportAll() -> [String: [[String: String]]] {
        var result: [String: [[String: String]]] = [:]
        for (key, _) in UserDefaults.standard.dictionaryRepresentation() where key.hasPrefix(prefix) {
            let cityId = String(key.dropFirst(prefix.count))
            guard !cityId.isEmpty else { continue }
            let list = stored(cityId: cityId).map { ["name": $0.name, "address": $0.address] }
            if !list.isEmpty { result[cityId] = list }
        }
        return result
    }

    static func importAll(_ data: [String: Any]) {
        for (cityId, value) in data {
            guard let raw = value as? [[String: Any]] else { continue }
            let list = raw.compactMap { item -> StoredMosque? in
                guard let name = item["name"] as? String, !name.isEmpty else { return nil }
                return StoredMosque(name: name, address: item["address"] as? String ?? "")
            }
            save(cityId: cityId, list: list)
        }
    }

    private static func stored(cityId: String) -> [StoredMosque] {
        guard let data = UserDefaults.standard.data(forKey: prefix + cityId),
              let list = try? JSONDecoder().decode([StoredMosque].self, from: data) else {
            return []
        }
        return list
    }

    private static func save(cityId: String, list: [StoredMosque]) {
        if let data = try? JSONEncoder().encode(list) {
            UserDefaults.standard.set(data, forKey: prefix + cityId)
        }
    }

    private struct StoredMosque: Codable {
        let name: String
        let address: String
    }
}
