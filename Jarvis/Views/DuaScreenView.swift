//
//  DuaScreenView.swift
//  Jarvis
//
//  Экран «Дуа»: дуа из Корана и сунны с поиском, избранным и отправкой.
//

import SwiftUI

struct DuaScreenView: View {

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var isTyping = false
    @State private var shareTarget: Dua?
    @State private var isPreparingVideo = false
    @AppStorage(appLanguageKey) private var lang = AppLanguage.russian.rawValue

    private func t(_ ru: String, _ kk: String, _ uz: String) -> String {
        Lang.tr(lang, ru, kk, uz)
    }

    private func normalized(_ text: String) -> String {
        text.lowercased().replacingOccurrences(of: "ё", with: "е")
    }

    private var visibleDuas: [Dua] {
        let list = DuaStore.load()
        let words = normalized(query)
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)
        guard !words.isEmpty else { return list }
        return list.filter { dua in
            let haystack = normalized("\(dua.arabic) \(dua.transcription ?? "") \(dua.translation) \(dua.source)")
            return words.allSatisfy { haystack.contains($0) }
        }
    }

    private var emptyText: String {
        if DuaStore.load().isEmpty {
            return t("Дуа пока не загружены.", "Дұғалар әзірге жүктелмеген.", "Duolar hozircha yuklanmagan.")
        }
        if !query.trimmingCharacters(in: .whitespaces).isEmpty {
            return t(
                "Ничего не найдено. Попробуйте другие слова.",
                "Ештеңе табылмады. Басқа сөздермен көріңіз.",
                "Hech narsa topilmadi. Boshqa soʻzlar bilan urinib koʻring."
            )
        }
        return t("Дуа пока нет.", "Дұғалар әзірге жоқ.", "Hozircha duolar yoʻq.")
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
                            let list = visibleDuas
                            if list.isEmpty {
                                Text(emptyText)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity)
                                    .padding(.top, 36)
                                    .padding(.horizontal, 24)
                            } else {
                                ForEach(list) { dua in
                                    duaCard(dua)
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
            .navigationTitle(t("Дуа", "Дұға", "Duo"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(t("Готово", "Дайын", "Tayyor")) { dismiss() }
                        .foregroundStyle(Color.jarvisCyan)
                }
            }
        }
        .overlay {
            if isPreparingVideo {
                ZStack {
                    Color.black.opacity(0.45).ignoresSafeArea()
                    VStack(spacing: 10) {
                        ProgressView()
                            .tint(.white)
                        Text(t("Готовим видео с озвучкой…", "Дыбыспен видео дайындап жатырмыз…", "Ovozli video tayyorlanmoqda…"))
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    .padding(20)
                    .background(Color.jarvisPanel, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            }
        }
        .confirmationDialog(
            t("Поделиться дуа", "Дұғамен бөлісу", "Duo bilan ulashish"),
            isPresented: Binding(
                get: { shareTarget != nil },
                set: { if !$0 { shareTarget = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let dua = shareTarget {
                Button(t("Фото", "Фото", "Foto")) {
                    sharePhoto(dua)
                }
                if StoryShare.audioURL(for: dua) != nil {
                    Button(t("Видео с озвучкой", "Дыбыспен видео", "Ovozli video")) {
                        shareVideo(dua)
                    }
                }
            }
            Button(t("Отмена", "Болдырмау", "Bekor qilish"), role: .cancel) {}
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
                        ? t("Поиск по дуа…", "Дұғалардан іздеу…", "Duolardan qidirish…")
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

    private func speak(_ dua: Dua) {
        ContentSpeech.shared.stop()
        let parts = [dua.transcription, dua.translation]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
        let text = parts.joined(separator: ". ")
        let fallback = { ContentSpeech.shared.speak(text) }
        if let audio = dua.audio, !audio.isEmpty {
            let name = ((audio as NSString).lastPathComponent as NSString).deletingPathExtension
            if ContentSpeech.shared.playDuaAudio(name, fallback: fallback) {
                return
            }
        }
        let started = ContentSpeech.shared.playAyah(source: dua.source, fallback: fallback)
        if !started {
            fallback()
        }
    }

    private func shareText(for dua: Dua) -> String {
        var parts = [dua.arabic]
        if let transcription = dua.transcription, !transcription.isEmpty {
            parts.append(transcription)
        }
        parts.append(dua.translation)
        parts.append(dua.source)
        return parts.joined(separator: "\n\n")
    }

    private func sharePhoto(_ dua: Dua) {
        if let image = StoryShare.makeImage(StoryShare.content(for: dua)) {
            StoryShare.share(image: image, fallbackText: shareText(for: dua))
        }
    }

    private func shareVideo(_ dua: Dua) {
        guard let image = StoryShare.makeImage(StoryShare.content(for: dua)),
              let audio = StoryShare.audioURL(for: dua) else {
            sharePhoto(dua)
            return
        }
        isPreparingVideo = true
        let caption = shareText(for: dua) + "\n\n@yahya.namaz.app · https://instagram.com/yahya.namaz.app"
        Task {
            await StoryShare.shareVideo(image: image, audioURL: audio, fallbackText: caption)
            isPreparingVideo = false
        }
    }

    // MARK: - Dua card

    private func duaCard(_ dua: Dua) -> some View {
        let liked = DuaFavoritesStore.shared.isFavorite(dua.id)

        return VStack(alignment: .leading, spacing: 12) {
            Text(dua.arabic)
                .font(.system(size: 24))
                .foregroundStyle(.white.opacity(0.95))
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .fixedSize(horizontal: false, vertical: true)

            if let transcription = dua.transcription, !transcription.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text(t("Как читать", "Қалай оқу", "Qanday o‘qish").uppercased())
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(1.5)
                        .foregroundStyle(Color.jarvisCyan.opacity(0.75))
                    Text(transcription)
                        .font(.body)
                        .foregroundStyle(.white.opacity(0.88))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(
                    Color.jarvisCyan.opacity(0.06),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
            }

            OrnamentDivider()
                .frame(maxWidth: .infinity)

            Text(dua.translation)
                .font(.body)
                .foregroundStyle(.white.opacity(0.88))
                .fixedSize(horizontal: false, vertical: true)

            HStack(alignment: .center, spacing: 10) {
                Text(dua.source)
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Spacer()

                Button {
                    DuaFavoritesStore.shared.toggle(dua.id)
                } label: {
                    Image(systemName: liked ? "heart.fill" : "heart")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(liked ? Color.jarvisCyan : Color.jarvisCyan.opacity(0.6))
                        .frame(width: 34, height: 34)
                        .background(Color.jarvisCyan.opacity(liked ? 0.18 : 0.08), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(liked
                    ? t("Убрать из избранного", "Таңдаулылардан алып тастау", "Tanlanganlardan olib tashlash")
                    : t("В избранное", "Таңдаулыларға", "Tanlanganlarga"))
            }

            HStack(alignment: .center, spacing: 8) {
                Spacer(minLength: 6)

                Button {
                    speak(dua)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 12, weight: .semibold))
                        Text(t("Слушать", "Тыңдау", "Tinglash"))
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(Color.jarvisCyan)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.jarvisCyan.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    shareTarget = dua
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
    DuaScreenView()
}
