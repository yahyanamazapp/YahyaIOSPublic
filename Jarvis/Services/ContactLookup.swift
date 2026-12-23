//
//  ContactLookup.swift
//  Jarvis
//
//  Finds a contact by the name the user said, even when the name is
//  in a different case: «маме» finds «Мама», «анне» finds «Анна».
//

import Contacts
import Foundation

enum ContactLookupError: LocalizedError {
    case accessDenied
    case failed

    var errorDescription: String? {
        switch self {
        case .accessDenied:
            return "Нет доступа к контактам. Включите его в Настройках."
        case .failed:
            return "Не получилось посмотреть контакты."
        }
    }
}

enum ContactLookup {

    struct Match: Identifiable {
        let name: String
        let phone: String
        var id: String { "\(phone)-\(name)" }
    }

    /// Все контакты с номером телефона — для выбора получателя.
    @MainActor
    static func allContacts() async throws -> [Match] {
        let store = CNContactStore()
        let granted: Bool = await withCheckedContinuation { continuation in
            store.requestAccess(for: .contacts) { ok, _ in
                continuation.resume(returning: ok)
            }
        }
        guard granted else { throw ContactLookupError.accessDenied }

        let keys: [CNKeyDescriptor] = [
            CNContactGivenNameKey as CNKeyDescriptor,
            CNContactFamilyNameKey as CNKeyDescriptor,
            CNContactNicknameKey as CNKeyDescriptor,
            CNContactPhoneNumbersKey as CNKeyDescriptor,
        ]
        let request = CNContactFetchRequest(keysToFetch: keys)
        request.sortOrder = .givenName

        var result: [Match] = []
        do {
            try store.enumerateContacts(with: request) { contact, _ in
                guard let phone = contact.phoneNumbers.first?.value.stringValue else { return }
                let fullName = [contact.givenName, contact.familyName].filter { !$0.isEmpty }.joined(separator: " ")
                let name = fullName.isEmpty ? (contact.nickname.isEmpty ? phone : contact.nickname) : fullName
                result.append(Match(name: name, phone: phone))
            }
        } catch {
            throw ContactLookupError.failed
        }
        return result
    }

    @MainActor
    static func find(name rawName: String) async throws -> Match? {
        let store = CNContactStore()
        let granted: Bool = await withCheckedContinuation { continuation in
            store.requestAccess(for: .contacts) { ok, _ in
                continuation.resume(returning: ok)
            }
        }
        guard granted else { throw ContactLookupError.accessDenied }

        let queryTokens = rawName.split(separator: " ").map { stem(String($0)) }.filter { !$0.isEmpty }
        guard !queryTokens.isEmpty else { return nil }

        let keys: [CNKeyDescriptor] = [
            CNContactGivenNameKey as CNKeyDescriptor,
            CNContactFamilyNameKey as CNKeyDescriptor,
            CNContactNicknameKey as CNKeyDescriptor,
            CNContactPhoneNumbersKey as CNKeyDescriptor,
        ]
        let request = CNContactFetchRequest(keysToFetch: keys)

        var bestScore = 0
        var bestMatch: Match?

        do {
            try store.enumerateContacts(with: request) { contact, _ in
                guard let phone = contact.phoneNumbers.first?.value.stringValue else { return }

                let nameParts = [contact.givenName, contact.familyName, contact.nickname].filter { !$0.isEmpty }
                let tokens = nameParts.flatMap { $0.split(separator: " ").map { stem(String($0)) } }
                guard !tokens.isEmpty else { return }

                var score = 0
                for query in queryTokens {
                    if tokens.contains(query) {
                        score += 2
                    } else if tokens.contains(where: { stemMatch(query, $0) }) {
                        score += 1
                    } else {
                        return
                    }
                }

                guard score > bestScore else { return }
                bestScore = score

                let fullName = [contact.givenName, contact.familyName].filter { !$0.isEmpty }.joined(separator: " ")
                let shownName = fullName.isEmpty ? (contact.nickname.isEmpty ? phone : contact.nickname) : fullName
                bestMatch = Match(name: shownName, phone: phone)
            }
        } catch {
            return nil
        }

        return bestMatch
    }

    // MARK: - Name matching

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

    private static func stemMatch(_ first: String, _ second: String) -> Bool {
        guard !first.isEmpty, !second.isEmpty else { return false }
        return first == second || first.hasPrefix(second) || second.hasPrefix(first)
    }
}
