//
//  HadithExtraView.swift
//  Jarvis
//
//  Арабский текст и транскрипция дуа, зикра или салавата в карточке хадиса.
//

import SwiftUI

struct HadithExtraView: View {

    let extra: HadithExtra
    @AppStorage(appLanguageKey) private var lang = AppLanguage.russian.rawValue

    private func t(_ ru: String, _ kk: String, _ uz: String) -> String {
        Lang.tr(lang, ru, kk, uz)
    }

    var body: some View {
        if !extra.arabic.isEmpty && !extra.transcription.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text(extra.note.uppercased())
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(1.5)
                    .foregroundStyle(Color.jarvisCyan.opacity(0.75))
                Text(extra.arabic)
                    .font(.system(size: 24))
                    .foregroundStyle(.white.opacity(0.95))
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .environment(\.layoutDirection, .rightToLeft)
                    .fixedSize(horizontal: false, vertical: true)
                Text(t("Как читать", "Қалай оқу", "Qanday o‘qish").uppercased())
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(1.5)
                    .foregroundStyle(Color.jarvisCyan.opacity(0.75))
                Text(extra.transcription)
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.88))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Color.jarvisCyan.opacity(0.06),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
        }
    }
}
