//
//  ContentView.swift
//  Jarvis
//

import SwiftUI

struct ContentView: View {

    @State private var model = JarvisViewModel()
    @State private var draft = ""
    @State private var showSettings = false
    @State private var isTyping = false
    @State private var prayerScreenFocus = PrayerScreenView.Focus.countdown
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(appLanguageKey) private var lang = AppLanguage.russian.rawValue

    private func t(_ ru: String, _ kk: String, _ uz: String) -> String {
        Lang.tr(lang, ru, kk, uz)
    }

    var body: some View {
        ZStack {
            IslamicBackground()

            VStack(spacing: 0) {
                header
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                Spacer(minLength: 4)

                OrbView(listener: model.listener, phase: phase)
                    .frame(maxWidth: .infinity)
                    .frame(height: isTyping ? 170 : 270)
                    .animation(.easeInOut(duration: 0.2), value: isTyping)

                Text(model.statusText)
                    .font(.footnote)
                    .foregroundStyle(model.listener.isListening ? Color.jarvisCyan.opacity(0.85) : .secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .padding(.top, 4)
                    .animation(.easeInOut(duration: 0.25), value: model.statusText)

                Spacer(minLength: 8)

                conversation
                    .frame(maxHeight: isTyping ? 130 : 190)

                inputRow
                    .padding(.horizontal, 20)
                    .padding(.top, 10)

                if isTyping {
                    RussianKeyboardView(text: $draft, onSubmit: sendDraft)
                        .padding(.top, 8)
                        .padding(.bottom, 4)
                        .transition(.opacity)
                } else {
                    micButton
                        .padding(.top, 12)
                        .padding(.bottom, 10)
                }
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showSettings) {
            SettingsView(model: model)
        }
        .sheet(isPresented: Binding(
            get: { model.showPrayerScreen },
            set: { model.showPrayerScreen = $0 }
        )) {
            PrayerScreenView(focus: prayerScreenFocus)
        }
        .sheet(isPresented: Binding(
            get: { model.showHadithsScreen },
            set: { model.showHadithsScreen = $0 }
        )) {
            HadithsScreenView()
        }
        .sheet(isPresented: Binding(
            get: { model.showFavoritesScreen },
            set: { model.showFavoritesScreen = $0 }
        )) {
            FavoritesScreenView()
        }
        .sheet(isPresented: Binding(
            get: { model.showHelpScreen },
            set: { model.showHelpScreen = $0 }
        )) {
            HelpScreenView()
        }
        .sheet(isPresented: Binding(
            get: { model.showTasbihScreen },
            set: { model.showTasbihScreen = $0 }
        )) {
            TasbihView()
        }
        .sheet(isPresented: Binding(
            get: { model.showDuasScreen },
            set: { model.showDuasScreen = $0 }
        )) {
            DuaScreenView()
        }
        .sheet(item: Binding(
            get: { model.scheduleShare },
            set: { model.scheduleShare = $0 }
        )) { request in
            ContactPickerView(hadith: request.body) { contact in
                // После закрытия выбора контакта открываем окно нового сообщения.
                let draft = MessageDraft(recipients: [contact.phone], body: request.body)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                    Task { @MainActor in
                        MessageComposer.present(draft)
                    }
                }
            }
        }
        .task {
            await PrayerTimesService.shared.refresh()
        }
        .onChange(of: scenePhase) { _, phase in
            // Пока приложение было свёрнуто, счёт тасбиха могли изменить в виджете.
            if phase == .active {
                WidgetBridge.pullTasbihFromWidget()
            }
        }
        .onOpenURL { url in
            // Нажатие на виджет открывает свою часть Яхьи:
            // «Намаз и хадис» — экран намаза, «Ифтар и сухур» и
            // «Время намаза» — времена намаза на сегодня.
            guard url.scheme == "adam" else { return }
            switch url.host {
            case "tasbih":
                model.showTasbihScreen = true
                return
            case "iftar", "times":
                prayerScreenFocus = .times
            default:
                prayerScreenFocus = .countdown
            }
            model.showPrayerScreen = true
        }
    }

    private var phase: OrbView.Phase {
        if model.isSpeaking { return .speaking }
        if model.isThinking { return .thinking }
        if !model.listener.isListening { return .idle }
        if model.isAwake { return .awake }
        return .listening
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            HStack(spacing: 8) {
                Image(systemName: "moon.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.jarvisCyan)
                    .rotationEffect(.degrees(-20))
                Text("ЯХЬЯ")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .tracking(4)
                    .foregroundStyle(Color.jarvisCyan.opacity(0.9))
                Circle()
                    .fill(model.listener.isListening ? Color.adamEmerald : Color.adamEmerald.opacity(0.3))
                    .frame(width: 6, height: 6)
                    .shadow(color: .adamEmerald.opacity(model.listener.isListening ? 0.8 : 0), radius: 6)
            }

            Spacer()

            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(.white.opacity(0.75))
                    .frame(width: 40, height: 40)
                    .background(Color.jarvisPanel, in: Circle())
            }
            .accessibilityLabel(t("Настройки", "Баптаулар", "Sozlamalar"))
        }
    }

    // MARK: - Conversation

    private var conversation: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 8) {
                    if model.messages.isEmpty {
                        VStack(spacing: 12) {
                            Text("بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ")
                                .font(.system(size: 21, weight: .regular))
                                .foregroundStyle(Color.jarvisCyan.opacity(0.9))
                                .multilineTextAlignment(.center)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)

                            OrnamentDivider()
                                .frame(width: 130)

                            Text(t(
                                "Позовите меня по имени и скажите команду.\nНапример: «Яхья, открой настройки».",
                                "Мені атымен шақырып, команда айтыңыз.\nМысалы: «Яхья, открой настройки».",
                                "Meni ismim bilan chaqirib, buyruq ayting.\nMasalan: «Яхья, открой настройки»."
                            ))
                                .font(.footnote)
                                .foregroundStyle(.white.opacity(0.45))
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 18)
                        .padding(.horizontal, 24)
                    }

                    ForEach(model.messages) { message in
                        bubble(message)
                            .id(message.id)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
            .onChange(of: model.messages.count) {
                if let last = model.messages.last {
                    withAnimation(.easeOut(duration: 0.2)) {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func bubble(_ message: JarvisMessage) -> some View {
        if message.role == .jarvis, let card = message.card {
            eventCard(message: message, card: card)
        } else if message.role == .jarvis, let hadith = message.hadith {
            hadithCard(hadith)
        } else if message.role == .jarvis, let forecast = message.forecast {
            forecastCard(message: message, card: forecast)
        } else {
            HStack {
                if message.role == .user { Spacer(minLength: 40) }

                Text(message.text)
                    .font(.subheadline)
                    .foregroundStyle(message.role == .jarvis ? Color.white.opacity(0.92) : .white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(message.role == .jarvis ? Color.jarvisPanel : Color.jarvisCyan.opacity(0.22))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(
                                message.role == .jarvis ? Color.jarvisCyan.opacity(0.15) : Color.jarvisCyan.opacity(0.35),
                                lineWidth: 1
                            )
                    )

                if message.role == .jarvis { Spacer(minLength: 40) }
            }
            .frame(maxWidth: .infinity, alignment: message.role == .user ? .trailing : .leading)
        }
    }

    // MARK: - Week forecast card

    private func forecastCard(message: JarvisMessage, card: JarvisMessage.ForecastCard) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "calendar")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.jarvisCyan)
                    .frame(width: 34, height: 34)
                    .background(Color.jarvisCyan.opacity(0.12), in: Circle())

                Text(message.text)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.jarvisCyan.opacity(0.9))
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }

            ForEach(Array(card.days.enumerated()), id: \.element.id) { index, day in
                HStack(spacing: 10) {
                    Text(forecastDayLabel(day.date))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.92))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(width: 104, alignment: .leading)

                    Text(weatherConditionText(day.condition))
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.7))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    Spacer(minLength: 4)

                    Text("\(tempText(day.low)) … \(tempText(day.high))")
                        .font(.subheadline.monospacedDigit().weight(.semibold))
                        .foregroundStyle(Color.jarvisCyan)
                }

                if index < card.days.count - 1 {
                    Divider()
                        .overlay(Color.jarvisCyan.opacity(0.08))
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.jarvisPanel, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.jarvisCyan.opacity(0.28), lineWidth: 1)
        )
    }

    private func forecastDayLabel(_ date: Date) -> String {
        let calendar = Calendar.current
        let now = Date()
        if Talk.isEnglish {
            if calendar.isDate(date, inSameDayAs: now) { return "Today" }
            if let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)),
               calendar.isDate(date, inSameDayAs: tomorrow) { return "Tomorrow" }
            if let dayAfter = calendar.date(byAdding: .day, value: 2, to: calendar.startOfDay(for: now)),
               calendar.isDate(date, inSameDayAs: dayAfter) { return "Day after tomorrow" }
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US")
            formatter.dateFormat = "EEE, d MMM"
            return formatter.string(from: date)
        }
        if calendar.isDate(date, inSameDayAs: now) {
            return t("Сегодня", "Бүгін", "Bugun")
        }
        if let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)),
           calendar.isDate(date, inSameDayAs: tomorrow) {
            return t("Завтра", "Ертең", "Ertaga")
        }
        if let dayAfter = calendar.date(byAdding: .day, value: 2, to: calendar.startOfDay(for: now)),
           calendar.isDate(date, inSameDayAs: dayAfter) {
            return t("Послезавтра", "Бүрсігүні", "Indinga")
        }
        let formatter = DateFormatter()
        formatter.locale = Lang.locale
        formatter.dateFormat = "EEE, d MMM"
        let text = formatter.string(from: date)
        return text.prefix(1).uppercased() + text.dropFirst()
    }

    private func tempText(_ value: Double) -> String {
        "\(Int(value.rounded()))°"
    }

    // MARK: - Hadith card

    private func hadithCard(_ hadith: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "book")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.jarvisCyan)
                    .frame(width: 26, height: 26)
                    .background(Color.jarvisCyan.opacity(0.12), in: Circle())

                Text(t("Хадис дня", "Күннің хадисі", "Kunning hadisi"))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.jarvisCyan.opacity(0.9))

                Spacer(minLength: 4)

                HadithFavoriteButton(hadith: hadith)
            }

            Text(hadith)
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.88))
                .fixedSize(horizontal: false, vertical: true)
                .lineLimit(3)

            if let extra = HadithExtraStore.extra(for: hadith) {
                HadithExtraView(extra: extra)
            }

            HStack(alignment: .center, spacing: 8) {
                Text(hadithSource(hadith))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer(minLength: 6)

                HadithSendButton(hadith: hadith)

                ShareLink(item: "«\(hadith)» — \(hadithSource(hadith))") {
                    HStack(spacing: 5) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 10, weight: .semibold))
                        Text(t("Поделиться", "Бөлісу", "Ulashish"))
                            .font(.caption2.weight(.semibold))
                    }
                    .foregroundStyle(Color.jarvisCyan)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.jarvisCyan.opacity(0.12), in: Capsule())
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.jarvisPanel, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.jarvisCyan.opacity(0.28), lineWidth: 1)
        )
    }

    // MARK: - Meeting card

    private func eventCard(message: JarvisMessage, card: JarvisMessage.EventCard) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "calendar.badge.plus")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.jarvisCyan)
                    .frame(width: 34, height: 34)
                    .background(Color.jarvisCyan.opacity(0.12), in: Circle())

                Text(message.text)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.jarvisCyan.opacity(0.9))
            }

            Text(card.title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                Image(systemName: "clock")
                    .foregroundStyle(Color.jarvisCyan.opacity(0.8))
                Text(cardDateLine(card))
                    .foregroundStyle(.white.opacity(0.85))
            }
            .font(.subheadline)

            Text(t(
                "Скажите «да», чтобы сохранить, или «нет», чтобы отменить.",
                "Сақтау үшін «да», болдырмау үшін «нет» деңіз.",
                "Saqlash uchun «da», bekor qilish uchun «net» deng."
            ))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.jarvisPanel, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.jarvisCyan.opacity(0.28), lineWidth: 1)
        )
    }

    private func cardDateLine(_ card: JarvisMessage.EventCard) -> String {
        let calendar = Calendar.current
        let timeFormatter = DateFormatter()
        timeFormatter.locale = Lang.locale
        timeFormatter.dateFormat = "HH:mm"
        let times = "\(timeFormatter.string(from: card.start))–\(timeFormatter.string(from: card.end))"

        let now = Date()
        if calendar.isDate(card.start, inSameDayAs: now) {
            return "\(t("Сегодня", "Бүгін", "Bugun")) · \(times)"
        }
        if let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)),
           calendar.isDate(card.start, inSameDayAs: tomorrow) {
            return "\(t("Завтра", "Ертең", "Ertaga")) · \(times)"
        }
        let dayFormatter = DateFormatter()
        dayFormatter.locale = Lang.locale
        dayFormatter.dateFormat = "d MMMM, EEEE"
        let day = dayFormatter.string(from: card.start)
        return "\(day.prefix(1).uppercased() + day.dropFirst()) · \(times)"
    }

    // MARK: - Input

    private var inputRow: some View {
        HStack(spacing: 8) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isTyping.toggle()
                }
            } label: {
                HStack(spacing: 8) {
                    Text(draft.isEmpty ? t("Напишите команду…", "Команданы жазыңыз…", "Buyruqni yozing…") : draft)
                        .font(.body)
                        .foregroundStyle(draft.isEmpty ? Color.white.opacity(0.4) : .white)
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

            Button(action: sendDraft) {
                Image(systemName: "arrow.up")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.jarvisBackground)
                    .frame(width: 42, height: 42)
                    .background(
                        draft.trimmingCharacters(in: .whitespaces).isEmpty
                            ? Color.jarvisCyan.opacity(0.35)
                            : Color.jarvisCyan,
                        in: Circle()
                    )
            }
            .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
            .accessibilityLabel(t("Отправить команду", "Команданы жіберу", "Buyruqni yuborish"))
        }
    }

    private func sendDraft() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        draft = ""
        withAnimation(.easeInOut(duration: 0.2)) {
            isTyping = false
        }
        model.submit(text)
    }

    // MARK: - Microphone

    private var isMicActive: Bool {
        model.listener.isListening || model.isSpeaking
    }

    private var micButton: some View {
        Button {
            if model.isSpeaking {
                model.stopSpeaking()
            } else {
                Task { await model.toggleListening() }
            }
        } label: {
            ZStack {
                if isMicActive {
                    Circle()
                        .stroke(Color.jarvisCyan.opacity(0.25), lineWidth: 8)
                        .frame(width: 84, height: 84)
                }
                Circle()
                    .fill(isMicActive ? Color.jarvisCyan : Color.jarvisPanel)
                    .frame(width: 68, height: 68)
                    .overlay(
                        Circle().stroke(Color.jarvisCyan.opacity(isMicActive ? 0 : 0.35), lineWidth: 1.5)
                    )
                    .shadow(color: .jarvisCyan.opacity(isMicActive ? 0.45 : 0), radius: 18)

                Image(systemName: model.isSpeaking ? "speaker.wave.2.fill" : (model.listener.isListening ? "mic.fill" : "mic"))
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(isMicActive ? Color.jarvisBackground : Color.jarvisCyan)
            }
            .frame(width: 88, height: 88)
        }
        .disabled(model.listener.isStarting)
        .accessibilityLabel(model.isSpeaking
            ? t("Остановить голос", "Дауысты тоқтату", "Ovozni toʻxtatish")
            : (model.listener.isListening
                ? t("Выключить слух", "Тыңдауды өшіру", "Tinglashni oʻchirish")
                : t("Включить слух", "Тыңдауды қосу", "Tinglashni yoqish")))
        .animation(.easeInOut(duration: 0.25), value: isMicActive)
    }
}

#Preview {
    ContentView()
}
