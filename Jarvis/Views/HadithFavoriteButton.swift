//
//  HadithFavoriteButton.swift
//  Jarvis
//
//  Сердечко для избранного в карточке хадиса.
//

import SwiftUI

struct HadithFavoriteButton: View {

    let hadith: String
    @AppStorage(appLanguageKey) private var lang = AppLanguage.russian.rawValue

    private func t(_ ru: String, _ kk: String, _ uz: String) -> String {
        Lang.tr(lang, ru, kk, uz)
    }

    var body: some View {
        let liked = FavoritesStore.shared.isFavorite(hadith)

        Button {
            FavoritesStore.shared.toggle(hadith)
        } label: {
            Image(systemName: liked ? "heart.fill" : "heart")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(liked ? Color.jarvisCyan : Color.white.opacity(0.5))
                .frame(width: 36, height: 36)
                .background(Color.jarvisCyan.opacity(liked ? 0.14 : 0.06), in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(liked
            ? t("Убрать из избранного", "Таңдаулыдан алу", "Tanlanganlardan olib tashlash")
            : t("В избранное", "Таңдаулыға қосу", "Tanlanganlarga qoʻshish"))
    }
}
