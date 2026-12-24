//
//  PrayerScreenView.swift
//  Jarvis
//
//  Экран «Намаз»: обратный отсчёт до следующего намаза в тонком кольце
//  с полумесяцем, времена на сегодня и хадис дня.
//

import SwiftUI

struct PrayerScreenView: View {

    /// Часть экрана, которую открывает виджет: начало с обратным отсчётом
    /// или времена намаза на сегодня.
    enum Focus {
        case countdown
        case times
    }

    @Environment(\.dismiss) private var dismiss
    var focus: Focus = .countdown
    private let service = PrayerTimesService.shared
    @AppStorage(appLanguageKey) private var lang = AppLanguage.russian.rawValue

    private func t(_ ru: String, _ kk: String, _ uz: String) -> String {
        Lang.tr(lang, ru, kk, uz)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                IslamicBackground()

                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 20) {
                            countdown.id("countdown")
                            todayList.id("times")
                            hadithCard.id("hadith")
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 12)
                        .padding(.bottom, 28)
                    }
                    .scrollIndicators(.hidden)
                    .onAppear {
                        guard focus == .times else { return }
                        // Виджет «Ифтар и сухур» и «Время намаза» открывают времена намаза.
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                            withAnimation(.easeInOut(duration: 0.35)) {
                                proxy.scrollTo("times", anchor: .top)
                            }
                        }
                    }
                }
            }
            .navigationTitle(t("Намаз", "Намаз", "Namoz"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(t("Готово", "Дайын", "Tayyor")) { dismiss() }
                        .foregroundStyle(Color.jarvisCyan)
                }
            }
        }
        .preferredColorScheme(.dark)
        .task {
            await PrayerTimesService.shared.refresh()
        }
    }

    // MARK: - Countdown

    private var countdown: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let next = service.nextPrayer(after: context.date)

            ZStack {
                Circle()
                    .stroke(Color.jarvisCyan.opacity(0.22), lineWidth: 2)

                VStack(spacing: 6) {
                    Image(systemName: "moon.fill")
                        .font(.system(size: 22, weight: .medium))
                        .foregroundStyle(Color.jarvisCyan)
                        .rotationEffect(.degrees(-20))

                    Text(next.map { Self.countdownText($0.date.timeIntervalSince(context.date)) } ?? "--:--:--")
                        .font(.system(size: 40, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)

                    Text(next.map { t("до намаза «\($0.name)»", "«\($0.name)» намазына дейін", "«\($0.name)» namoziga qadar") }
                         ?? t("время намаза не загружено", "намаз уақыты жүктелмеген", "namoz vaqti yuklanmagan"))
                        .font(.footnote)
                        .foregroundStyle(Color.jarvisCyan.opacity(0.8))
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 18)
            }
            .frame(width: 240, height: 240)
            .padding(.top, 6)
        }
    }

    // MARK: - Today

    private var todayList: some View {
        TimelineView(.periodic(from: .now, by: 20.0)) { context in
            let now = context.date
            let times = service.todayTimes
            let nextID = service.nextPrayer(after: now)?.id

            VStack(spacing: 0) {
                if times.isEmpty {
                    Text(service.status)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                } else {
                    ForEach(Array(times.enumerated()), id: \.element.id) { index, prayer in
                        let passed = prayer.date <= now
                        let isNext = prayer.id == nextID
                        let color = isNext
                            ? Color.jarvisCyan
                            : Color.white.opacity(passed ? 0.35 : 0.9)

                        HStack {
                            Text(prayer.name)
                                .font(.body.weight(isNext ? .semibold : .regular))
                                .foregroundStyle(color)
                            Spacer()
                            Text(Self.timeText(prayer.date))
                                .font(.body.monospacedDigit())
                                .foregroundStyle(color)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 13)

                        if index < times.count - 1 {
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
        }
    }

    // MARK: - Hadith

    private var hadithCard: some View {
        let hadith = HadithStore.hadithOfTheDay()

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "book")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.jarvisCyan)
                Text(t("ХАДИС ДНЯ", "КҮННІҢ ХАДИСІ", "KUNNING HADISI"))
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(1.5)
                    .foregroundStyle(Color.jarvisCyan.opacity(0.8))
            }

            if let hadith {
                Text(hadith)
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.9))
                    .fixedSize(horizontal: false, vertical: true)
                    .lineLimit(3)
                if let extra = HadithExtraStore.extra(for: hadith) {
                    HadithExtraView(extra: extra)
                }
                Text(hadithSource(hadith))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else {
                Text(t("Хадисы пока не загружены.", "Хадистер әзірге жүктелмеген.", "Hadislar hozircha yuklanmagan."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.jarvisPanel, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.jarvisCyan.opacity(0.12), lineWidth: 1)
        )
    }

    // MARK: - Formatting

    private static func countdownText(_ remaining: TimeInterval) -> String {
        let total = max(0, Int(remaining.rounded(.down)))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }

    private static func timeText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Lang.locale
        formatter.timeZone = PrayerTimesService.shared.timeZone
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}

#Preview {
    PrayerScreenView()
}
