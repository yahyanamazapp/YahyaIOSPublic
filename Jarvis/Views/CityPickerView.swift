//
//  CityPickerView.swift
//  Jarvis
//
//  Выбор города для времени намаза: крупные города России и поиск по названию.
//

import SwiftUI

struct CityPickerView: View {

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var isTyping = false
    @State private var autoCity = UserDefaults.standard.bool(forKey: CityLocator.autoCityKey)
    @State private var locating = false
    @State private var locationStatus: String?
    @AppStorage(appLanguageKey) private var lang = AppLanguage.russian.rawValue

    private func t(_ ru: String, _ kk: String, _ uz: String) -> String {
        Lang.tr(lang, ru, kk, uz)
    }

    private var cities: [PrayerCity] {
        PrayerCity.search(query)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                IslamicBackground()

                VStack(spacing: 0) {
                    geoControls
                        .padding(.horizontal, 20)
                        .padding(.top, 8)

                    searchField
                        .padding(.horizontal, 20)
                        .padding(.top, 8)

                    ScrollView {
                        LazyVStack(spacing: 0) {
                            if cities.isEmpty {
                                Text(t(
                                    "Город не найден. Попробуйте другое название.",
                                    "Қала табылмады. Басқа атаумен көріңіз.",
                                    "Shahar topilmadi. Boshqa nom bilan urinib koʻring."
                                ))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.top, 32)
                                    .padding(.horizontal, 24)
                            } else {
                                ForEach(Array(cities.enumerated()), id: \.element.id) { index, city in
                                    cityRow(city)
                                    if index < cities.count - 1 {
                                        Divider()
                                            .overlay(Color.jarvisCyan.opacity(0.08))
                                            .padding(.horizontal, 16)
                                    }
                                }
                            }
                        }
                        .background(Color.jarvisPanel, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(Color.jarvisCyan.opacity(0.12), lineWidth: 1)
                        )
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
            .navigationTitle(t("Город для намаза", "Намаз үшін қала", "Namoz uchun shahar"))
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

    private var geoControls: some View {
        VStack(spacing: 8) {
            Button {
                requestCity(enableAuto: false)
            } label: {
                HStack(spacing: 8) {
                    if locating {
                        ProgressView()
                            .tint(Color.jarvisCyan)
                    } else {
                        Image(systemName: "location.fill")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    Text(locating
                        ? t("Определяю город…", "Қала анықталуда…", "Shahar aniqlanmoqda…")
                        : t("Определить мой город", "Менің қаламды анықтау", "Shahrimni aniqlash"))
                        .font(.subheadline.weight(.semibold))
                }
                .foregroundStyle(Color.jarvisCyan)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(Color.jarvisPanel, in: Capsule())
                .overlay(Capsule().stroke(Color.jarvisCyan.opacity(0.18), lineWidth: 1))
            }
            .buttonStyle(.plain)

            Toggle(isOn: Binding(
                get: { autoCity },
                set: { value in
                    autoCity = value
                    UserDefaults.standard.set(value, forKey: CityLocator.autoCityKey)
                    if value {
                        requestCity(enableAuto: true)
                    } else {
                        locationStatus = nil
                    }
                }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(t("Определять автоматически", "Автоматты түрде анықтау", "Avtomatik aniqlash"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    Text(t("По геолокации при запуске", "Іске қосылғанда геолокация бойынша", "Ishga tushganda geolokatsiya boʻyicha"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .tint(Color.jarvisCyan)

            if let locationStatus {
                Text(locationStatus)
                    .font(.caption)
                    .foregroundStyle(Color.jarvisCyan.opacity(0.85))
                    .multilineTextAlignment(.center)
            }
        }
    }

    private func requestCity(enableAuto: Bool) {
        guard !locating else { return }
        locating = true
        locationStatus = nil
        Task {
            let city = await CityLocator.shared.requestNearestCity()
            locating = false
            if let city {
                await PrayerTimesService.shared.select(city)
                locationStatus = t(
                    "Выбран ближайший город: \(city.name)",
                    "Ең жақын қала таңдалды: \(city.name)",
                    "Eng yaqin shahar tanlandi: \(city.name)"
                )
                dismiss()
            } else {
                if enableAuto {
                    autoCity = false
                    UserDefaults.standard.set(false, forKey: CityLocator.autoCityKey)
                }
                locationStatus = t(
                    "Не удалось определить город. Разрешите доступ к геолокации.",
                    "Қаланы анықтау мүмкін болмады. Геолокацияға рұқсат беріңіз.",
                    "Shaharni aniqlab boʻlmadi. Geolokatsiyaga ruxsat bering."
                )
            }
        }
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
                    Text(query.isEmpty ? t("Поиск города…", "Қала іздеу…", "Shahar qidirish…") : query)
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

    private func cityRow(_ city: PrayerCity) -> some View {
        let selected = city.id == PrayerTimesService.shared.city.id
        return Button {
            Task {
                await PrayerTimesService.shared.select(city)
                dismiss()
            }
        } label: {
            HStack {
                Text(city.name)
                    .font(.body.weight(selected ? .semibold : .regular))
                    .foregroundStyle(selected ? Color.jarvisCyan : Color.white.opacity(0.9))
                Spacer()
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.jarvisCyan)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    CityPickerView()
}
