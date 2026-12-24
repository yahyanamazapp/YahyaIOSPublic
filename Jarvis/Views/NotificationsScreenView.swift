//
//  NotificationsScreenView.swift
//  Jarvis
//
//  Экран «Уведомления»: намаз (переключатель, город, азан) и время
//  уведомлений с хадисами — поменять, убрать или добавить.
//

import SwiftUI

struct NotificationsScreenView: View {

    @Environment(\.dismiss) private var dismiss
    @State private var showCityPicker = false
    @State private var editingSlot: HadithTimeSlot?
    @State private var editDate = Date()
    @AppStorage(appLanguageKey) private var lang = AppLanguage.russian.rawValue

    private let service = PrayerTimesService.shared

    private func t(_ ru: String, _ kk: String, _ uz: String) -> String {
        Lang.tr(lang, ru, kk, uz)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                IslamicBackground()

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        prayerSection
                        hadithSection

                        Button {
                            service.addHadithSlot()
                            reschedule()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "plus")
                                    .font(.system(size: 14, weight: .bold))
                                Text(t("Добавить время", "Уақыт қосу", "Vaqt qoʻshish"))
                                    .font(.subheadline.weight(.semibold))
                            }
                            .foregroundStyle(Color.jarvisCyan)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.jarvisPanel, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(Color.jarvisCyan.opacity(0.25), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(20)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle(t("Уведомления", "Хабарламалар", "Bildirishnomalar"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(t("Готово", "Дайын", "Tayyor")) { dismiss() }
                        .foregroundStyle(Color.jarvisCyan)
                }
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showCityPicker) {
            CityPickerView()
        }
        .sheet(item: $editingSlot) { slot in
            timePicker(for: slot)
        }
    }

    // MARK: - Prayer

    private var prayerSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            header(t("Намаз", "Намаз", "Namoz"))

            VStack(alignment: .leading, spacing: 10) {
                Toggle(isOn: Binding(
                    get: { service.prayerNotificationsEnabled },
                    set: { newValue in
                        service.prayerNotificationsEnabled = newValue
                        reschedule()
                    }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(t("Уведомления о намазе", "Намаз туралы хабарламалар", "Namoz haqida bildirishnomalar"))
                            .foregroundStyle(.white)
                        Text(t(
                            "Напоминание в начале каждого времени намаза.",
                            "Әр намаз уақытының басында еске салу.",
                            "Har namoz vaqti boshida eslatma."
                        ))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .tint(Color.jarvisCyan)

                Divider().overlay(Color.jarvisCyan.opacity(0.08))

                Toggle(isOn: Binding(
                    get: { service.advanceRemindersEnabled },
                    set: { newValue in
                        service.advanceRemindersEnabled = newValue
                        reschedule()
                    }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(t("Напоминать заранее", "Алдын ала эскертүү", "Oldindan eslatish"))
                            .foregroundStyle(.white)
                        Text(t(
                            "За 10 минут до начала каждого намаза придёт отдельное уведомление с названием, временем и городом.",
                            "Әр намаздың басталуына 10 минут қалғанда атауы, уақыты және қаласы көрсетілген бөлек хабарлама келеді.",
                            "Har namoz boshlanishiga 10 daqiqa qolganda nomi, vaqti va shahri koʻrsatilgan alohida bildirishnoma keladi."
                        ))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .tint(Color.jarvisCyan)

                Divider().overlay(Color.jarvisCyan.opacity(0.08))

                Toggle(isOn: Binding(
                    get: { service.fastingRemindersEnabled },
                    set: { newValue in
                        service.fastingRemindersEnabled = newValue
                        reschedule()
                    }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(t(
                            "Напоминать об ифтаре и сухуре заранее",
                            "Ифтар және сәхур туралы алдын ала еске салу",
                            "Iftar va sahur haqida oldindan eslatish"
                        ))
                            .foregroundStyle(.white)
                        Text(t(
                            "За 30 минут до Магриба и до Фаджра придёт отдельное уведомление с временем и городом.",
                            "Магриб пен Фаджрға 30 минут қалғанда уақыты мен қаласы көрсетілген бөлек хабарлама келеді.",
                            "Magrib va Fajrga 30 daqiqa qolganda vaqti va shahri koʻrsatilgan alohida bildirishnoma keladi."
                        ))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .tint(Color.jarvisCyan)

                Divider().overlay(Color.jarvisCyan.opacity(0.08))

                Toggle(isOn: Binding(
                    get: { service.fridayRemindersEnabled },
                    set: { newValue in
                        service.fridayRemindersEnabled = newValue
                        reschedule()
                    }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(t(
                            "Напоминать о пятничной молитве",
                            "Жұма намазын еске салу",
                            "Juma namozini eslatish"
                        ))
                            .foregroundStyle(.white)
                        Text(t(
                            "В четверг вечером и в пятницу утром придёт отдельное напоминание о Джуме с временем и городом.",
                            "Бейсенбі кешке және жұма таңертең Джума туралы уақыты мен қаласы көрсетілген бөлек хабарлама келеді.",
                            "Payshanba kechqurun va juma kuni ertalab Juma haqida vaqti va shahri koʻrsatilgan alohida bildirishnoma keladi."
                        ))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .tint(Color.jarvisCyan)

                Divider().overlay(Color.jarvisCyan.opacity(0.08))

                Toggle(isOn: Binding(
                    get: { service.kahfRemindersEnabled },
                    set: { newValue in
                        service.kahfRemindersEnabled = newValue
                        reschedule()
                    }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(t(
                            "Сура «Аль-Кахф» в пятницу",
                            "Жұмада «Әл-Кәһф» сүресі",
                            "Jumada «Al-Kahf» surasi"
                        ))
                            .foregroundStyle(.white)
                        Text(t(
                            "В четверг вечером и в пятницу утром придёт напоминание прочитать суру.",
                            "Бейсенбі кешке және жұма таңертең сүрені оқу туралы еске салу келеді.",
                            "Payshanba kechqurun va juma kuni ertalab surani oʻqish haqida eslatma keladi."
                        ))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .tint(Color.jarvisCyan)

                Divider().overlay(Color.jarvisCyan.opacity(0.08))

                Button {
                    showCityPicker = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "mappin.and.ellipse")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.jarvisCyan)
                            .frame(width: 20)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(t("Город для намаза", "Намаз үшін қала", "Namoz uchun shahar"))
                                .font(.subheadline)
                                .foregroundStyle(.white)
                            Text(service.cityName)
                                .font(.caption)
                                .foregroundStyle(Color.jarvisCyan.opacity(0.85))
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)

                Divider().overlay(Color.jarvisCyan.opacity(0.08))

                Toggle(isOn: Binding(
                    get: { AdhanPlayer.shared.isEnabled },
                    set: { newValue in
                        AdhanPlayer.shared.isEnabled = newValue
                        reschedule()
                    }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(t("Азан в момент намаза", "Намаз мезетінде азан", "Namoz vaqtida azon"))
                            .foregroundStyle(.white)
                        Text(t(
                            "Короткий азан вместе с уведомлением, если телефон не в беззвучном режиме.",
                            "Телефон дыбыссыз режимде болмаса, хабарламамен бірге қысқа азан.",
                            "Telefon ovozsiz rejimda boʻlmasa, bildirishnoma bilan qisqa azon."
                        ))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .tint(Color.jarvisCyan)

                Divider().overlay(Color.jarvisCyan.opacity(0.08))

                Toggle(isOn: Binding(
                    get: { AdhanPlayer.shared.isDuaEnabled },
                    set: { newValue in
                        AdhanPlayer.shared.isDuaEnabled = newValue
                        reschedule()
                    }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(t("Дуа после азана", "Азаннан кейінгі дұға", "Azondan keyingi du'o"))
                            .foregroundStyle(.white)
                        Text(t(
                            "После звука азана в момент намаза прозвучит короткое дуа.",
                            "Азан дыбысынан кейін намаз мезетінде қысқа дұға оқылады.",
                            "Azon ovozidan keyin namoz vaqtida qisqa du'o o'qiladi."
                        ))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .tint(Color.jarvisCyan)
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

    // MARK: - Hadith times

    private var hadithSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            header(t("Время хадисов", "Хадистер уақыты", "Hadislar vaqti"))

            VStack(spacing: 0) {
                if service.hadithSlots.isEmpty {
                    Text(t(
                        "Время не добавлено.",
                        "Уақыт қосылмаған.",
                        "Vaqt qoʻshilmagan."
                    ))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                } else {
                    ForEach(Array(service.hadithSlots.enumerated()), id: \.element.id) { index, slot in
                        hadithSlotRow(slot)
                        if index < service.hadithSlots.count - 1 {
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

    private func hadithSlotRow(_ slot: HadithTimeSlot) -> some View {
        HStack(spacing: 8) {
            Button {
                beginEditing(slot)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "clock")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.jarvisCyan)
                        .frame(width: 20)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(slot.text)
                            .font(.title3.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                        Text(t("Хадис", "Хадис", "Hadis"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                service.removeHadithSlot(slot)
                reschedule()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(.white.opacity(0.35))
                    .frame(width: 34, height: 34)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(t("Убрать время", "Уақытты өшіру", "Vaqtni oʻchirish"))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: - Time picker

    private func timePicker(for slot: HadithTimeSlot) -> some View {
        NavigationStack {
            ZStack {
                IslamicBackground()

                VStack(spacing: 16) {
                    Text(t("Время хадиса", "Хадис уақыты", "Hadis vaqti"))
                        .font(.headline)
                        .foregroundStyle(.white)

                    DatePicker(
                        "",
                        selection: $editDate,
                        displayedComponents: .hourAndMinute
                    )
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .environment(\.locale, Locale(identifier: "ru_RU"))
                    .colorScheme(.dark)
                }
                .padding(.top, 12)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(t("Отмена", "Болдырмау", "Bekor qilish")) {
                        editingSlot = nil
                    }
                    .foregroundStyle(.secondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(t("Готово", "Дайын", "Tayyor")) {
                        saveEditing(slot)
                    }
                    .foregroundStyle(Color.jarvisCyan)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func beginEditing(_ slot: HadithTimeSlot) {
        var components = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        components.hour = slot.hour
        components.minute = slot.minute
        components.second = 0
        editDate = Calendar.current.date(from: components) ?? Date()
        editingSlot = slot
    }

    private func saveEditing(_ slot: HadithTimeSlot) {
        let components = Calendar.current.dateComponents([.hour, .minute], from: editDate)
        service.updateHadithSlot(slot, hour: components.hour ?? slot.hour, minute: components.minute ?? slot.minute)
        editingSlot = nil
        reschedule()
    }

    // MARK: - Helpers

    private func reschedule() {
        Task {
            await PrayerTimesService.shared.refresh()
        }
    }

    private func header(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(size: 11, weight: .semibold))
            .tracking(1.5)
            .foregroundStyle(Color.jarvisCyan.opacity(0.7))
    }
}

#Preview {
    NotificationsScreenView()
}
