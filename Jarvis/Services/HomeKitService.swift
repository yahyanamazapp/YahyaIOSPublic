//
//  HomeKitService.swift
//  Jarvis
//
//  Controls lights, switches and scenes of the Home app by voice.
//

import Foundation
import HomeKit
import Observation

@MainActor
@Observable
final class HomeKitService: NSObject, HMHomeManagerDelegate {

    static let shared = HomeKitService()

    private let manager = HMHomeManager()
    private var waiters: [CheckedContinuation<[HMHome], Never>] = []
    private var isReady = false

    private override init() {
        super.init()
        manager.delegate = self
    }

    // MARK: - Homes

    private func loadHomes() async -> [HMHome] {
        if isReady {
            return manager.homes
        }
        let timeout = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 6_000_000_000)
            guard !Task.isCancelled else { return }
            self?.resumeWaiters()
        }
        let homes = await withCheckedContinuation { (continuation: CheckedContinuation<[HMHome], Never>) in
            waiters.append(continuation)
        }
        timeout.cancel()
        return homes
    }

    private func resumeWaiters() {
        guard !waiters.isEmpty else { return }
        let current = manager.homes
        let pending = waiters
        waiters.removeAll()
        for continuation in pending {
            continuation.resume(returning: current)
        }
    }

    nonisolated func homeManagerDidUpdateHomes(_ manager: HMHomeManager) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.isReady = true
            self.resumeWaiters()
        }
    }

    private func unavailableMessage() -> String {
        if manager.authorizationStatus == .authorized {
            return "В приложении «Дом» пока нет ни одного дома. Добавьте его и устройства — и я смогу ими управлять."
        }
        return "Нет доступа к умному дому. Разрешите HomeKit в Настройках."
    }

    // MARK: - Devices

    private struct Candidate {
        let home: HMHome
        let room: String
        let name: String
        let characteristic: HMCharacteristic
        let typeWords: [String]
    }

    private static let powerServiceTypes: Set<String> = [
        HMServiceTypeLightbulb, HMServiceTypeSwitch, HMServiceTypeOutlet, HMServiceTypeFan,
        HMServiceTypeAirPurifier, HMServiceTypeHeaterCooler, HMServiceTypeHumidifierDehumidifier,
    ]

    private static func typeWords(for serviceType: String) -> [String] {
        switch serviceType {
        case HMServiceTypeLightbulb:
            return ["свет", "лампа", "люстра", "светильник", "бра", "освещение", "light", "lamp", "bulb"]
        case HMServiceTypeSwitch:
            return ["выключатель", "розетка", "switch"]
        case HMServiceTypeOutlet:
            return ["розетка", "outlet", "plug"]
        case HMServiceTypeFan:
            return ["вентилятор", "fan"]
        case HMServiceTypeAirPurifier:
            return ["очиститель", "purifier"]
        case HMServiceTypeHeaterCooler:
            return ["обогреватель", "кондиционер", "heater"]
        case HMServiceTypeHumidifierDehumidifier:
            return ["увлажнитель", "осушитель", "humidifier"]
        default:
            return []
        }
    }

    private func powerCharacteristic(in service: HMService) -> HMCharacteristic? {
        service.characteristics.first { $0.characteristicType == HMCharacteristicTypePowerState }
            ?? service.characteristics.first { $0.characteristicType == "on" }
    }

    private func candidates(in homes: [HMHome]) -> [Candidate] {
        var result: [Candidate] = []
        for home in homes {
            for accessory in home.accessories {
                for service in accessory.services where Self.powerServiceTypes.contains(service.serviceType) {
                    guard let characteristic = powerCharacteristic(in: service) else { continue }
                    result.append(Candidate(
                        home: home,
                        room: accessory.room?.name ?? "Без комнаты",
                        name: accessory.name,
                        characteristic: characteristic,
                        typeWords: Self.typeWords(for: service.serviceType)
                    ))
                    break
                }
            }
        }
        return result
    }

    private func write(_ value: Bool, to characteristic: HMCharacteristic) async -> Bool {
        await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            characteristic.writeValue(value) { error in
                continuation.resume(returning: error == nil)
            }
        }
    }

    // MARK: - Power

    /// Turns devices on or off. `query` describes the room and the device,
    /// like «свет на кухне»; «всё» switches every device in every home.
    func setPower(_ power: Bool, query: String) async -> String {
        let homes = await loadHomes()
        guard !homes.isEmpty else { return unavailableMessage() }

        let all = candidates(in: homes)
        let raw = query.lowercased().replacingOccurrences(of: "ё", with: "е")
        let rawTokens = raw.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
        let queryWords = Self.nameWords(raw)

        let everything = queryWords.isEmpty
            || rawTokens.contains(where: { ["все", "всем", "всех", "всего", "весь", "вся", "all"].contains($0) })

        if everything {
            guard !all.isEmpty else {
                return "В доме нет устройств, которые я умею переключать."
            }
            var changed = 0
            var failed = 0
            for candidate in all {
                if await write(power, to: candidate.characteristic) {
                    changed += 1
                } else {
                    failed += 1
                }
            }
            guard changed > 0 else {
                return "Не получилось \(power ? "включить" : "выключить") устройства. Проверьте, что они на связи."
            }
            let verb = power ? "Включил" : "Выключил"
            var text = "\(verb) \(changed) \(Self.plural(changed, "устройство", "устройства", "устройств"))."
            if failed > 0 {
                text += " Не ответили: \(failed)."
            }
            return text
        }

        let matched = all.filter { candidate in
            let tokens = Self.stems(of: candidate.name)
                + Self.stems(of: candidate.room)
                + candidate.typeWords.flatMap { Self.stems(of: $0) }
            return queryWords.allSatisfy { Self.matches($0, tokens) }
        }

        guard !matched.isEmpty else {
            return "Не нашёл устройство «\(query)». Доступные: \(summary(all))."
        }

        var changed = 0
        var last: Candidate?
        for candidate in matched {
            if await write(power, to: candidate.characteristic) {
                changed += 1
                last = candidate
            }
        }

        guard changed > 0 else {
            return "Не получилось переключить «\(matched.first?.name ?? query)». Проверьте, что устройство на связи."
        }

        if matched.count == 1, let only = last {
            let whereText = only.room == "Без комнаты" ? "" : ", комната \(only.room)"
            return "Готово: «\(only.name)»\(whereText) — \(power ? "включено" : "выключено")."
        }
        return "Готово: \(power ? "включено" : "выключено") \(changed) \(Self.plural(changed, "устройство", "устройства", "устройств"))."
    }

    // MARK: - Scenes

    /// Runs a scene by name; an empty name lists the scenes there are.
    func runScene(named rawName: String) async -> String {
        let homes = await loadHomes()
        guard !homes.isEmpty else { return unavailableMessage() }

        let scenes = homes.flatMap { home in
            home.actionSets
                .filter { $0.actionSetType == HMActionSetTypeUserDefined }
                .map { (home: home, scene: $0) }
        }
        guard !scenes.isEmpty else {
            return "В доме нет сцен. Создайте их в приложении «Дом»."
        }

        let queryWords = Self.sceneWords(rawName)
        guard !queryWords.isEmpty else {
            return "Доступные сцены: \(scenes.map(\.scene.name).joined(separator: ", "))."
        }

        let matched = scenes.filter { item in
            let tokens = Self.stems(of: item.scene.name)
            return queryWords.allSatisfy { Self.matches($0, tokens) }
        }
        guard let first = matched.first else {
            return "Не нашёл сцену «\(rawName)». Доступные сцены: \(scenes.map(\.scene.name).joined(separator: ", "))."
        }

        let ok = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            first.home.executeActionSet(first.scene) { error in
                continuation.resume(returning: error == nil)
            }
        }
        return ok ? "Запускаю сцену «\(first.scene.name)»." : "Не получилось запустить сцену «\(first.scene.name)»."
    }

    // MARK: - List

    func listDevices() async -> String {
        let homes = await loadHomes()
        guard !homes.isEmpty else { return unavailableMessage() }

        let all = candidates(in: homes)
        var parts: [String] = []
        if all.isEmpty {
            parts.append("Устройств, которые я умею переключать, в доме пока нет.")
        } else {
            parts.append("Доступные устройства. \(summary(all)).")
        }

        let scenes = homes.flatMap { home in
            home.actionSets
                .filter { $0.actionSetType == HMActionSetTypeUserDefined }
                .map(\.name)
        }
        if !scenes.isEmpty {
            parts.append("Сцены: \(scenes.joined(separator: ", ")).")
        }
        return parts.joined(separator: " ")
    }

    private func summary(_ candidates: [Candidate]) -> String {
        var order: [String] = []
        var rooms: [String: [String]] = [:]
        for candidate in candidates {
            if rooms[candidate.room] == nil {
                order.append(candidate.room)
                rooms[candidate.room] = []
            }
            if rooms[candidate.room]?.contains(candidate.name) == false {
                rooms[candidate.room]?.append(candidate.name)
            }
        }
        return order.map { room in
            "\(room): \((rooms[room] ?? []).joined(separator: ", "))"
        }.joined(separator: "; ")
    }

    // MARK: - Words

    private static let fillerWords: Set<String> = [
        "в", "во", "на", "и", "пожалуйста", "плиз", "мне", "комната", "комнате", "комнату", "комнаты",
        "устройство", "устройства", "устройств", "умном", "доме", "дом", "the", "комнату",
    ]

    private static let sceneVerbs: Set<String> = [
        "сцену", "сцена", "сцены", "сцен", "запусти", "запустить", "выполни", "выполнить",
        "включи", "включить", "активируй", "пожалуйста", "scene",
    ]

    private static func nameWords(_ text: String) -> [String] {
        text.split(separator: " ")
            .map { stem(String($0)) }
            .filter { !$0.isEmpty && !fillerWords.contains($0) && $0.count >= 2 }
    }

    private static func sceneWords(_ text: String) -> [String] {
        text.split(separator: " ")
            .map { stem(String($0)) }
            .filter { !$0.isEmpty && !sceneVerbs.contains($0) && !fillerWords.contains($0) && $0.count >= 2 }
    }

    private static func stems(of text: String) -> [String] {
        text.split(whereSeparator: { $0 == " " || $0 == "-" || $0 == "_" })
            .map { stem(String($0)) }
            .filter { !$0.isEmpty }
    }

    private static func stem(_ word: String) -> String {
        let lower = word.lowercased().replacingOccurrences(of: "ё", with: "е")
        let endings = ["ою", "ею", "ой", "ей", "а", "я", "у", "ю", "е", "ы", "и", "о"]
        for ending in endings {
            if lower.hasSuffix(ending), lower.count - ending.count >= 2 {
                return String(lower.dropLast(ending.count))
            }
        }
        return lower
    }

    private static func matches(_ token: String, _ candidates: [String]) -> Bool {
        candidates.contains { $0 == token || $0.hasPrefix(token) || token.hasPrefix($0) }
    }

    private static func plural(_ n: Int, _ one: String, _ few: String, _ many: String) -> String {
        let mod10 = n % 10
        let mod100 = n % 100
        if mod10 == 1 && mod100 != 11 { return one }
        if (2...4).contains(mod10) && !(12...14).contains(mod100) { return few }
        return many
    }
}
