//
//  HadithsScreenView.swift
//  Jarvis
//
//  Экран «Хадисы»: все загруженные хадисы «Сахих аль-Бухари» в одну колонку,
//  поиск по словам, у каждого — «Поделиться» и сердечко для избранного.
//

import SwiftUI

struct HadithsScreenView: View {

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var isTyping = false
    @State private var showFavoritesOnly = false
    @AppStorage(appLanguageKey) private var lang = AppLanguage.russian.rawValue

    private func t(_ ru: String, _ kk: String, _ uz: String) -> String {
        Lang.tr(lang, ru, kk, uz)
    }

    private var visibleHadiths: [String] {
        var list = HadithStore.load()
        if showFavoritesOnly {
            let favorites = FavoritesStore.shared.favorites
            list = list.filter { favorites.contains($0) }
        }
        let words = query
            .lowercased()
            .replacingOccurrences(of: "ё", with: "е")
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)
        guard !words.isEmpty else { return list }
        return list.filter { hadith in
            let text = hadith.lowercased().replacingOccurrences(of: "ё", with: "е")
            return words.allSatisfy { text.contains($0) }
        }
    }

    private var emptyText: String {
        if HadithStore.load().isEmpty {
            return t("Хадисы пока не загружены.", "Хадистер әзірге жүктелмеген.", "Hadislar hozircha yuklanmagan.")
        }
        if !query.trimmingCharacters(in: .whitespaces).isEmpty {
            return t("Ничего не найдено. Попробуйте другие слова.", "Ештеңе табылмады. Басқа сөздермен көріңіз.", "Hech narsa topilmadi. Boshqa soʻzlar bilan urinib koʻring.")
        }
        if showFavoritesOnly {
            return t(
                "В избранном пока пусто. Нажмите сердечко на хадисе.",
                "Таңдаулылар әзірге бос. Хадистегі жүрекшені басыңыз.",
                "Tanlanganlar hozircha boʻsh. Hadisdagi yurakchani bosing."
            )
        }
        return t("Ничего не найдено. Попробуйте другие слова.", "Ештеңе табылмады. Басқа сөздермен көріңіз.", "Hech narsa topilmadi. Boshqa soʻzlar bilan urinib koʻring.")
    }

    var body: some View {
        NavigationStack {
            ZStack {
                IslamicBackground()

                VStack(spacing: 0) {
                    searchField
                        .padding(.horizontal, 20)
                        .padding(.top, 8)

                    filterSwitcher
                        .padding(.horizontal, 20)
                        .padding(.top, 10)

                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            let list = visibleHadiths
                            if list.isEmpty {
                                Text(emptyText)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity)
                                    .padding(.top, 32)
                                    .padding(.horizontal, 24)
                            } else {
                                if showFavoritesOnly {
                                    Text(t("Избранные", "Таңдаулылар", "Tanlanganlar").uppercased())
                                        .font(.system(size: 11, weight: .semibold))
                                        .tracking(1.5)
                                        .foregroundStyle(Color.jarvisCyan.opacity(0.7))
                                }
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
            .navigationTitle(t("Хадисы", "Хадистер", "Hadislar"))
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

    // MARK: - All / Favorites

    private var filterSwitcher: some View {
        HStack(spacing: 4) {
            filterButton(
                title: t("Все", "Барлығы", "Barchasi"),
                isSelected: !showFavoritesOnly
            ) {
                showFavoritesOnly = false
            }
            filterButton(
                title: "\(t("Избранные", "Таңдаулылар", "Tanlanganlar")) (\(FavoritesStore.shared.favorites.count))",
                isSelected: showFavoritesOnly
            ) {
                showFavoritesOnly = true
            }
        }
        .padding(4)
        .background(Color.jarvisPanel, in: Capsule())
        .overlay(Capsule().stroke(Color.jarvisCyan.opacity(0.12), lineWidth: 1))
    }

    private func filterButton(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? Color.jarvisBackground : Color.white.opacity(0.8))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(isSelected ? Color.jarvisCyan : Color.clear, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Hadith card

    private func hadithCard(_ hadith: String) -> some View {
        let liked = FavoritesStore.shared.isFavorite(hadith)
        let extra = HadithExtraStore.extra(for: hadith)
        let shareText = "«\(hadith)» — Сахих аль-Бухари"

        return VStack(alignment: .leading, spacing: 12) {
            Text(hadith)
                .font(.system(size: 19))
                .foregroundStyle(.white.opacity(0.92))
                .fixedSize(horizontal: false, vertical: true)

            if let extra {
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

            HStack(alignment: .center, spacing: 10) {
                Text("Сахих аль-Бухари")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()

                HadithFavoriteButton(hadith: hadith)
            }

            HStack(alignment: .center, spacing: 8) {
                Spacer(minLength: 6)

                HadithSendButton(hadith: hadith)

                Button {
                    if let image = StoryShare.makeImage(
                        StoryShare.content(forHadith: hadith, extra: extra)
                    ) {
                        StoryShare.share(image: image, fallbackText: shareText)
                    }
                } label: {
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
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.jarvisPanel, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.jarvisCyan.opacity(liked ? 0.4 : 0.12), lineWidth: 1)
        )
    }
}

#Preview {
    HadithsScreenView()
}
