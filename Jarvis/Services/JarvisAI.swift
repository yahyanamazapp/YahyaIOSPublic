//
//  JarvisAI.swift
//  Jarvis
//
//  Asks a language model when the command is not one of the built-in ones.
//

import Foundation

enum JarvisAIError: LocalizedError {
    case missingKey
    case badURL
    case badResponse
    case server(status: Int)
    case empty

    var errorDescription: String? {
        switch self {
        case .missingKey: return "Ключ ИИ не задан."
        case .badURL: return "Неверный адрес службы ИИ."
        case .badResponse: return "Служба ИИ вернула непонятный ответ."
        case .server(let status): return "Служба ИИ ответила ошибкой \(status)."
        case .empty: return "Служба ИИ ничего не ответила."
        }
    }
}

@MainActor
final class JarvisAI {

    static let shared = JarvisAI()
    static let keyName = "OPENAI_API_KEY"

    private init() {}

    private static var systemPrompt: String {
        if Talk.isEnglish {
            return """
            You are Yahya — a calm, polite and slightly ironic Muslim voice assistant living on the user's phone. \
            Answer in English, briefly — one or two sentences, without lists, tables, headings, links or emoji: \
            your answer will be spoken aloud. You may gently use «Assalamu alaykum», «inshaAllah», «alhamdulillah», \
            but do not overuse them. You remind the user about prayer times and send hadiths from Sahih al-Bukhari. \
            If you don't know something, say so honestly. If a question needs a phone action \
            (open an app, call, flashlight, timer), suggest a short command.
            """
        }
        return """
        Ты Яхья — спокойный, вежливый и слегка ироничный голосовой помощник-мусульманин, \
        который живёт в телефоне пользователя. Отвечай по-русски, коротко — одно-два предложения, \
        без списков, таблиц, заголовков, ссылок и эмодзи: твой ответ будет произнесён вслух. \
        Уместно и мягко используй «Ассаламу алейкум», «ин ша Аллах», «Алхамдулиллях», \
        но не пересыпай ими каждую фразу. На приветствие «Ассаламу алейкум» всегда отвечай \
        «Ва алейкум ассалам ва рахматуллах». Ты напоминаешь пользователю о времени намаза по Назрани \
        и присылаешь хадисы из «Сахих аль-Бухари». Если не знаешь ответа, честно скажи об этом. \
        Если вопрос требует действия на телефоне (открыть приложение, позвонить, фонарик, таймер), \
        подскажи коротко, какой командой это можно сделать.
        """
    }

    /// Sends the question to the language model and returns the answer as plain text for speech.
    func answer(question: String) async throws -> String {
        guard let key = ApiKeyManager.shared.get(key: Self.keyName), !key.isEmpty else {
            throw JarvisAIError.missingKey
        }
        guard let url = URL(string: "https://api.openai.com/v1/chat/completions") else {
            throw JarvisAIError.badURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 25
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")

        let body: [String: Any] = [
            "model": "gpt-4o-mini",
            "messages": [
                ["role": "system", "content": Self.systemPrompt],
                ["role": "user", "content": question],
            ],
            "max_tokens": 220,
            "temperature": 0.6,
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw JarvisAIError.badResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            throw JarvisAIError.server(status: http.statusCode)
        }

        let decoded = try JSONDecoder().decode(ChatResponse.self, from: data)
        guard let raw = decoded.choices.first?.message.content?.trimmingCharacters(in: .whitespacesAndNewlines),
              !raw.isEmpty else {
            throw JarvisAIError.empty
        }
        return Self.plainText(raw)
    }

    /// Removes markdown marks and line breaks so the answer reads well aloud.
    private static func plainText(_ text: String) -> String {
        let marks = CharacterSet(charactersIn: "*#`_>~|")
        let cleaned = text.unicodeScalars
            .filter { !marks.contains($0) }
            .map(Character.init)
        let joined = String(cleaned)
            .replacingOccurrences(of: "\n", with: " ")
        return joined.split(separator: " ").joined(separator: " ")
    }

    private struct ChatResponse: Decodable {
        struct Choice: Decodable {
            let message: Message
        }
        struct Message: Decodable {
            let content: String?
        }
        let choices: [Choice]
    }
}
