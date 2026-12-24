//
//  FavoritesScreenView.swift
//  Jarvis
//
//  Экран «Избранное»: только отмеченные сердечком хадисы крупными карточками.
//

import SwiftUI

struct FavoritesScreenView: View {

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var isTyping = false
    @AppStorage(appLanguageKey) private var lang = AppLanguage.russian.rawValue

    private func t(_ ru: String, _ kk: String, _ uz: String) -> String {
        Lang.tr(lang, ru, kk, uz)
    }

    /// Избранные в порядке списка хадисов, затем остальные отмеченные.
    private var favoriteHadiths: [String] {
        let favorites = FavoritesStore.shared.favorites
        let all = HadithStore.load()
        let known = all.filter { favorites.contains($0) }
        let extra = favorites.subtracting(all).sorted()
        return known + extra
    }

    private var visibleHadiths: [String] {
        let list = favoriteHadiths
        let words = query
            .lowercased()
            .replacingOccurrences(of: "ё", with: "е")
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)
        guard !words.isEmpty else { return list }
        return list.filter { hadith in
            let text = hadith.lowercased().replacingOccurrences(of: "ё", with: "е")
            let source = (hadithSource(hadith) + " Сахих аль-Бухари").lowercased().replacingOccurrences(of: "ё", with: "е")
            let haystack = text + " " + source
            return words.allSatisfy { haystack.contains($0) }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                IslamicBackground()

                VStack(spacing: 0) {
                    searchField
                        .padding(.horizontal, 20)
                        .padding(.top, 8)

                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 14) {
                            let list = visibleHadiths
                            if list.isEmpty {
                                Text(emptyText)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity)
                                    .padding(.top, 36)
                                    .padding(.horizontal, 24)
                            } else {
                                ForEach(list, id: \.self) { hadith in
                                    hadithCard(hadith)
                                }
                            }
                        }
                        .padding(20)
                    }
                    .scrollIndicators(.hidden)

                    if isTyping {
                        RussianKeyboardView(text: $query, onSubmit: {
                            withAnimation(.easeInOut(duration: 0.2)) { isTyping = false }
                        })
                    }
                }
            }
            .navigationTitle(t("Избранное", "Таңдаулылар", "Tanlanganlar"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(t("Готово", "Дайын", "Tayyor")) { dismiss() }
                        .foregroundStyle(Color.jarvisCyan)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var emptyText: String {
        if !query.trimmingCharacters(in: .whitespaces).isEmpty {
            return t("Ничего не найдено. Попробуйте другие слова.", "Ештеңе табылмады. Басқа сөздермен көріңіз.", "Hech narsa topilmadi. Boshqa soʻzlar bilan urinib koʻring.")
        }
        return t(
            "В избранном пока пусто. Нажмите сердечко на хадисе в чате или на экране «Хадисы», чтобы добавить его сюда.",
            "Таңдаулылар әзірге бос. Чаттағы немесе «Хадистер» экранындағы хадистегі жүрекшені басыңыз — ол осында пайда болады.",
            "Tanlanganlar hozircha boʻsh. Chatdagi yoki «Hadislar» ekranidagi hadisdagi yurakchani bosing — u shu yerga qoʻshiladi."
        )
    }

    // MARK: - Search

    private var searchField: some View {
        HStack(spacing: 8) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isTyping.toggle()
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(Color.jarvisCyan.opacity(0.75))
                    Text(query.isEmpty
                        ? t("Поиск по хадисам…", "Хадистерден іздеу…", "Hadislardan qidirish…")
                        : query)
                        .font(.body)
                        .foregroundStyle(query.isEmpty ? Color.white.opacity(0.4) : .white)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    Image(systemName: isTyping ? "keyboard.chevron.compact.down" : "keyboard")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Color.jarvisCyan.opacity(0.75))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background(Color.jarvisPanel, in: Capsule())
                .overlay(Capsule().stroke(Color.jarvisCyan.opacity(0.18), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isTyping
                ? t("Скрыть клавиатуру", "Пернетақтаны жасыру", "Klaviaturani yashirish")
                : t("Показать клавиатуру", "Пернетақтаны көрсету", "Klaviaturani koʻrsatish"))

            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(.white.opacity(0.4))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(t("Очистить поиск", "Іздеуді тазарту", "Qidiruvni tozalash"))
            }
        }
    }

    // MARK: - Large hadith card

    private func hadithCard(_ hadith: String) -> some View {
        let liked = FavoritesStore.shared.isFavorite(hadith)

        return VStack(alignment: .leading, spacing: 14) {
            Text(hadith)
                .font(.title3.weight(.medium))
                .foregroundStyle(.white.opacity(0.95))
                .fixedSize(horizontal: false, vertical: true)

            if let extra = HadithExtraStore.extra(for: hadith) {
                HadithExtraView(extra: extra)
            }

            HStack(alignment: .center, spacing: 10) {
                Text(hadithSource(hadith))
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Spacer()

                HadithFavoriteButton(hadith: hadith)
            }

            HStack(alignment: .center, spacing: 8) {
                Spacer(minLength: 6)

                HadithSendButton(hadith: hadith)

                ShareLink(item: "«\(hadith)» — \(hadithSource(hadith))") {
                    HStack(spacing: 6) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 12, weight: .semibold))
                        Text(t("Поделиться", "Бөлісу", "Ulashish"))
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(Color.jarvisCyan)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.jarvisCyan.opacity(0.12), in: Capsule())
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.jarvisPanel, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.jarvisCyan.opacity(liked ? 0.4 : 0.12), lineWidth: 1)
        )
    }
}

#Preview {
    FavoritesScreenView()
}
