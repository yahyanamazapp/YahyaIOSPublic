//
//  RussianKeyboardView.swift
//  Jarvis
//
//  Своя русская клавиатура для поля команд: работает на любом телефоне,
//  даже если русской раскладки в системе нет.
//

import SwiftUI

struct RussianKeyboardView: View {

    @Binding var text: String
    let onSubmit: () -> Void

    @State private var showDigits = false
    @AppStorage(appLanguageKey) private var lang = AppLanguage.russian.rawValue

    private func t(_ ru: String, _ kk: String, _ uz: String) -> String {
        Lang.tr(lang, ru, kk, uz)
    }

    private let letterRows: [[String]] = [
        ["й", "ц", "у", "к", "е", "н", "г", "ш", "щ", "з", "х", "ъ"],
        ["ф", "ы", "в", "а", "п", "р", "о", "л", "д", "ж", "э"],
        ["я", "ч", "с", "м", "и", "т", "ь", "б", "ю"],
    ]

    private let digitRows: [[String]] = [
        ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
        ["-", "+", ".", ",", ":", "!", "?", "(", ")", "/"],
    ]

    private var rows: [[String]] {
        showDigits ? digitRows : letterRows
    }

    var body: some View {
        VStack(spacing: 6) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 4) {
                    ForEach(row, id: \.self) { key in
                        Button {
                            text.append(key)
                        } label: {
                            Text(key)
                                .font(.system(size: 19, weight: .medium))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(minHeight: 44)
                                .background(Color.jarvisPanel, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(key)
                    }
                }
            }

            HStack(spacing: 4) {
                Button {
                    showDigits.toggle()
                } label: {
                    Text(showDigits ? "АБВ" : "123")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.jarvisCyan)
                        .frame(width: 58)
                        .frame(minHeight: 44)
                        .background(Color.jarvisPanel, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    text.append(" ")
                } label: {
                    Text(t("Пробел", "Бос орын", "Boʻsh joy"))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 44)
                        .background(Color.jarvisPanel, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    if !text.isEmpty { text.removeLast() }
                } label: {
                    Image(systemName: "delete.left")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.jarvisCyan)
                        .frame(width: 58)
                        .frame(minHeight: 44)
                        .background(Color.jarvisPanel, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(t("Стереть", "Өшіру", "Oʻchirish"))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.jarvisBackground)
    }
}

#Preview {
    ZStack(alignment: .bottom) {
        IslamicBackground()
        RussianKeyboardView(text: .constant(""), onSubmit: {})
    }
}
