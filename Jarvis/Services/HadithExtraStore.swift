//
//  HadithExtraStore.swift
//  Jarvis
//
//  Арабский текст и транскрипция дуа и зикра для хадисов, где они есть.
//

import Foundation

struct HadithExtra: Codable, Hashable {
    let index: Int
    let note: String
    let arabic: String
    let transcription: String
}

func hadithSource(_ hadith: String) -> String {
    if hadith.contains("один из лучших ваших дней — это пятница") {
        return "Сунан Абу Дауда, 1047 · Сунан Ибн Маджи, 1085"
    }
    return "Сахих аль-Бухари"
}

@MainActor
enum HadithExtraStore {

    private static var cache: [Int: HadithExtra]?

    static func all() -> [Int: HadithExtra] {
        if let cache {
            return cache
        }

        var result: [Int: HadithExtra] = [:]
        if let url = Bundle.main.url(forResource: "hadith_extras", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let list = try? JSONDecoder().decode([HadithExtra].self, from: data) {
            for item in list where !item.arabic.isEmpty && !item.transcription.isEmpty {
                result[item.index] = item
            }
        }
        cache = result
        return result
    }

    static func extra(for hadith: String) -> HadithExtra? {
        let hadiths = HadithStore.load()
        guard let index = hadiths.firstIndex(of: hadith) else {
            return nil
        }
        return all()[index]
    }
}
