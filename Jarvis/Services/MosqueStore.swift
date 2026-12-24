//
//  MosqueStore.swift
//  Jarvis
//
//  Мечети: встроенные, общая база с сервера и свои мечети пользователя.
//

import Foundation

enum MosqueStore {

    private static let prefix = "custom_mosques_"
    private static let sharedKey = "mosques_shared_json"
    private static let apiURLs = [
        "https://adamstats.freemilk.app/api/mosques",
        "https://adamstats-brrk--preview.freemilk.app/api/mosques",
    ]

    static func refreshRemote() async {
        for urlString in apiURLs {
            guard let url = URL(string: urlString),
                  let (data, _) = try? await URLSession.shared.data(from: url),
                  let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let list = root["mosques"] as? [[String: Any]],
                  let stored = try? JSONSerialization.data(withJSONObject: list) else { continue }
            UserDefaults.standard.set(stored, forKey: sharedKey)
            return
        }
    }

    static func submit(city: String, name: String, address: String) async {
        let payload: [String: String] = ["city": city, "name": name, "address": address]
        guard let body = try? JSONSerialization.data(withJSONObject: payload) else { return }
        for urlString in apiURLs {
            guard let url = URL(string: urlString) else { continue }
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = body
            if let (_, response) = try? await URLSession.shared.data(for: request),
               let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) {
                return
            }
        }
    }

    static func shared() -> [CentralMosqueInfo] {
        guard let data = UserDefaults.standard.data(forKey: sharedKey),
              let raw = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return []
        }
        return raw.compactMap { item in
            guard let name = item["name"] as? String, !name.isEmpty else { return nil }
            return CentralMosqueInfo(name: name, address: item["address"] as? String ?? "", city: item["city"] as? String ?? "")
        }
    }

    static func builtIn(for cityId: String) -> [CentralMosqueInfo] {
        QiblaInfo.mosques(for: cityId)
    }

    static func all(for cityId: String) -> [CentralMosqueInfo] {
        QiblaInfo.mosques(for: cityId) + shared() + custom(for: cityId)
    }

    static func sorted(_ mosques: [CentralMosqueInfo], cityName: String) -> [CentralMosqueInfo] {
        var seen = Set<String>()
        let unique = mosques.filter { item in
            let key = "\(item.name.lowercased())|\(item.address.lowercased())"
            return seen.insert(key).inserted
        }
        return unique.sorted { a, b in
            let ca = (a.city.isEmpty ? cityName : a.city).lowercased()
            let cb = (b.city.isEmpty ? cityName : b.city).lowercased()
            if ca != cb { return ca < cb }
            return a.name.lowercased() < b.name.lowercased()
        }
    }

    static func custom(for cityId: String) -> [CentralMosqueInfo] {
        guard let data = UserDefaults.standard.data(forKey: prefix + cityId),
              let list = try? JSONDecoder().decode([StoredMosque].self, from: data) else {
            return []
        }
        return list.map { CentralMosqueInfo(name: $0.name, address: $0.address, city: $0.city ?? "") }
    }

    static func add(cityId: String, name: String, address: String) {
        add(cityId: cityId, city: "", name: name, address: address)
    }

    static func add(cityId: String, city: String, name: String, address: String) {
        var list = stored(cityId: cityId)
        list.append(StoredMosque(name: name, address: address, city: city))
        save(cityId: cityId, list: list)
    }

    static func remove(cityId: String, mosque: CentralMosqueInfo) {
        var list = stored(cityId: cityId)
        guard let index = list.firstIndex(where: {
            $0.name == mosque.name && $0.address == mosque.address && ($0.city ?? "") == mosque.city
        }) else { return }
        list.remove(at: index)
        save(cityId: cityId, list: list)
    }

    static func exportAll() -> [String: [[String: String]]] {
        var result: [String: [[String: String]]] = [:]
        for (key, _) in UserDefaults.standard.dictionaryRepresentation() where key.hasPrefix(prefix) {
            let cityId = String(key.dropFirst(prefix.count))
            guard !cityId.isEmpty else { continue }
            let list = stored(cityId: cityId).map {
                ["name": $0.name, "address": $0.address, "city": $0.city ?? ""]
            }
            if !list.isEmpty { result[cityId] = list }
        }
        return result
    }

    static func importAll(_ data: [String: Any]) {
        for (cityId, value) in data {
            guard let raw = value as? [[String: Any]] else { continue }
            let list = raw.compactMap { item -> StoredMosque? in
                guard let name = item["name"] as? String, !name.isEmpty else { return nil }
                return StoredMosque(name: name, address: item["address"] as? String ?? "", city: item["city"] as? String ?? "")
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
        let city: String?
    }
}
