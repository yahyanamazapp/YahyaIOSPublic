//
//  HelpScreenView.swift
//  Jarvis
//
//  Экран «Помощь»: все голосовые команды Адама по разделам,
//  с поиском по словам и примером фразы у каждой.
//

import SwiftUI

struct HelpScreenView: View {

    struct Item: Identifiable {
        let id = UUID()
        let title: String
        let example: String
    }

    struct Section: Identifiable {
        let id = UUID()
        let title: String
        let items: [Item]
    }

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var isTyping = false
    @AppStorage(appLanguageKey) private var lang = AppLanguage.russian.rawValue

    private func t(_ ru: String, _ kk: String, _ uz: String) -> String {
        Lang.tr(lang, ru, kk, uz)
    }

    private var sections: [Section] {
        if Talk.isEnglish {
            return [
                Section(title: "Prayer", items: [
                    Item(title: "Next prayer", example: "Adam, when is the next prayer"),
                    Item(title: "Prayer times", example: "Adam, prayer times"),
                    Item(title: "Tomorrow's prayers", example: "Adam, when are tomorrow's prayers"),
                    Item(title: "Prayer screen", example: "Adam, open prayer"),
                    Item(title: "Iftar and suhur", example: "Adam, how long until iftar"),
                    Item(title: "Send prayer times", example: "Adam, send prayer schedule"),
                ]),
                Section(title: "Hadiths", items: [
                    Item(title: "Hadith of the day", example: "Adam, hadith"),
                    Item(title: "All hadiths", example: "Adam, open hadiths"),
                    Item(title: "Favorites", example: "Adam, open favorites"),
                    Item(title: "Read a favorite hadith", example: "Adam, read favorites"),
                ]),
                Section(title: "Weather", items: [
                    Item(title: "Weather", example: "Adam, weather"),
                    Item(title: "Week forecast", example: "Adam, week forecast"),
                ]),
                Section(title: "Phone", items: [
                    Item(title: "Flashlight", example: "Adam, flashlight on"),
                    Item(title: "Brightness", example: "Adam, brightness up"),
                    Item(title: "Battery", example: "Adam, battery"),
                    Item(title: "Time and date", example: "Adam, what time is it"),
                    Item(title: "Reminder", example: "Adam, remind me in 10 minutes to call mom"),
                    Item(title: "Timer", example: "Adam, timer for 5 minutes"),
                    Item(title: "Repeat", example: "Adam, repeat"),
                    Item(title: "Help", example: "Adam, what can you do"),
                ]),
            ]
        }

        return [
            Section(title: t("Намаз", "Намаз", "Namoz"), items: [
                Item(title: "Когда намаз", example: "«Адам, когда намаз» — следующий намаз и через сколько минут"),
                Item(title: "Время намаза", example: "«Адам, время намаза» — все времена на сегодня"),
                Item(title: "Время намаза на завтра", example: "«Адам, время намаза на завтра» — все времена на завтра"),
                Item(title: "Время намаза в другом городе", example: "«Адам, время намаза в Грозном», «когда намаз в Москве»"),
                Item(title: "До ифтара и сухура", example: "«Адам, сколько до ифтара» или «сколько до сухура»"),
                Item(title: "Отправить расписание", example: "«Адам, отправь расписание намаза» — сообщение с временами на сегодня"),
                Item(title: "Экран намаза", example: "«Адам, открой намаз» — отсчёт и хадис дня"),
                Item(title: "Город для намаза", example: "Настройки → Намаз → Город для намаза"),
                Item(title: "Азан и уведомления", example: "Настройки → Уведомления"),
            ]),
            Section(title: t("Хадисы", "Хадистер", "Hadislar"), items: [
                Item(title: "Хадис дня", example: "«Адам, хадис» — карточка с хадисом дня"),
                Item(title: "Все хадисы", example: "«Адам, открой хадисы» — список с поиском"),
                Item(title: "Избранные хадисы", example: "«Адам, открой избранное» — отмеченные сердечком"),
                Item(title: "Прочитай избранное", example: "«Адам, прочитай избранное» — вслух, повтор — следующий"),
            ]),
            Section(title: t("Погода", "Ауа райы", "Ob-havo"), items: [
                Item(title: "Погода", example: "«Адам, какая погода» — сейчас, днём и на завтра"),
                Item(title: "Погода в другом городе", example: "«Адам, какая погода в Москве», «погода на неделю в Казани»"),
                Item(title: "Прогноз на неделю", example: "«Адам, погода на неделю» — карточка на 7 дней"),
                Item(title: "Утренний брифинг", example: "«Адам, доброе утро» — погода, событие и напоминания"),
            ]),
            Section(title: t("Телефон", "Телефон", "Telefon"), items: [
                Item(title: "Фонарик", example: "«Адам, включи фонарик», «выключи фонарик»"),
                Item(title: "Яркость", example: "«Адам, яркость ярче», «яркость 50 процентов»"),
                Item(title: "Звонок", example: "«Адам, позвони маме»"),
                Item(title: "Сообщение", example: "«Адам, напиши маме, что буду поздно»"),
                Item(title: "Встреча", example: "«Адам, встреча с Анной завтра в три»"),
                Item(title: "Напоминание", example: "«Адам, напомни через 10 минут позвонить маме»"),
                Item(title: "Таймер", example: "«Адам, таймер на 5 минут»"),
                Item(title: "Приложения", example: "«Адам, открой настройки»"),
                Item(title: "Поиск", example: "«Адам, найди рецепт борща»"),
                Item(title: "Время и дата", example: "«Адам, который час»"),
                Item(title: "Батарея", example: "«Адам, заряд батареи»"),
                Item(title: "Повтори", example: "«Адам, повтори» — ещё раз озвучит последний ответ"),
                Item(title: "Помощь", example: "«Адам, что ты умеешь» — этот экран"),
            ]),
            Section(title: t("Умный дом", "Ақылды үй", "Aqlli uy"), items: [
                Item(title: "Свет", example: "«Адам, включи свет на кухне»"),
                Item(title: "Выключить всё", example: "«Адам, выключи всё»"),
                Item(title: "Сцены", example: "«Адам, запусти сцену Домой»"),
                Item(title: "Устройства", example: "«Адам, какие устройства дома»"),
            ]),
        ]
    }

    private var visibleSections: [Section] {
        let words = query
            .lowercased()
            .replacingOccurrences(of: "ё", with: "е")
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)
        let all = sections
        guard !words.isEmpty else { return all }

        return all.compactMap { section in
            let title = section.title.lowercased().replacingOccurrences(of: "ё", with: "е")
            let items = section.items.filter { item in
                let haystack = (item.title + " " + item.example + " " + title)
                    .lowercased()
                    .replacingOccurrences(of: "ё", with: "е")
                return words.allSatisfy { haystack.contains($0) }
            }
            guard !items.isEmpty else { return nil }
            return Section(title: section.title, items: items)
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
                        LazyVStack(alignment: .leading, spacing: 16) {
                            let list = visibleSections
                            if list.isEmpty {
                                Text(t("Ничего не найдено. Попробуйте другие слова.", "Ештеңе табылмады. Басқа сөздермен көріңіз.", "Hech narsa topilmadi. Boshqa soʻzlar bilan urinib koʻring."))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity)
                                    .padding(.top, 32)
                                    .padding(.horizontal, 24)
                            } else {
                                ForEach(list) { section in
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text(section.title.uppercased())
                                            .font(.system(size: 11, weight: .semibold))
                                            .tracking(1.5)
                                            .foregroundStyle(Color.jarvisCyan.opacity(0.8))

                                        VStack(alignment: .leading, spacing: 10) {
                                            ForEach(section.items) { item in
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(item.title)
                                                        .font(.subheadline.weight(.semibold))
                                                        .foregroundStyle(.white)
                                                    Text(item.example)
                                                        .font(.caption)
                                                        .foregroundStyle(.secondary)
                                                }
                                            }
                                        }
                                        .padding(16)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(Color.jarvisPanel, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                                .stroke(Color.jarvisCyan.opacity(0.12), lineWidth: 1)
                                        )
                                    }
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
            .navigationTitle(t("Помощь", "Көмек", "Yordam"))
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
                        ? t("Поиск по командам…", "Командалардан іздеу…", "Buyruqlardan qidirish…")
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
}

#Preview {
    HelpScreenView()
}
