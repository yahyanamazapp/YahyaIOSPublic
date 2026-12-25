//
//  SettingsView.swift
//  Jarvis
//

import SwiftUI
import AVFoundation
import UniformTypeIdentifiers

struct SettingsView: View {

    @Bindable var model: JarvisViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var showPrayerScreen = false
    @State private var showCityPicker = false
    @State private var showQiblaScreen = false
    @State private var showHadithsScreen = false
    @State private var showFavoritesScreen = false
    @State private var showHelpScreen = false
    @State private var showTasbihScreen = false
    @State private var showDuasScreen = false
    @State private var showDonateScreen = false
    @State private var showNotificationsScreen = false
    @State private var showAboutScreen = false
    @State private var exportDocument: BackupDocument?
    @State private var showExporter = false
    @State private var showImporter = false
    @State private var dataMessage: String?
    @State private var widgetKind = WidgetBridge.kind
    @AppStorage("AdamVoiceGender") private var voiceGender = VoiceGender.female.rawValue
    @AppStorage("AdamVoiceRate") private var voiceRate = 0.5
    @AppStorage(speechLanguageKey) private var speechLanguage = SpeechLanguage.russian.rawValue
    @AppStorage(appLanguageKey) private var lang = AppLanguage.russian.rawValue

    private var canOpenSettings: Bool {
        model.listener.isListening && model.listener.permissionDenied
    }

    private var hasAIKey: Bool {
        ApiKeyManager.shared.has(key: JarvisAI.keyName)
    }

    private func t(_ ru: String, _ kk: String, _ uz: String) -> String {
        Lang.tr(lang, ru, kk, uz)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    section(t("Язык", "Тіл", "Til")) {
                        ForEach(AppLanguage.allCases) { language in
                            Button {
                                lang = language.rawValue
                            } label: {
                                HStack {
                                    Text(language.title)
                                        .font(.subheadline.weight(lang == language.rawValue ? .semibold : .regular))
                                        .foregroundStyle(lang == language.rawValue ? Color.jarvisCyan : Color.white.opacity(0.9))
                                    Spacer()
                                    if lang == language.rawValue {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(Color.jarvisCyan)
                                    }
                                }
                                .padding(.vertical, 2)
                            }
                            .buttonStyle(.plain)
                        }
                        Text(t(
                            "Язык надписей в приложении. Голосовые команды и ответы Яхьи пока звучат по-русски.",
                            "Қолданбадағы жазулардың тілі. Дауыстық командалар мен Яхьяның жауаптары әзірге орысша.",
                            "Ilovadagi yozuvlar tili. Ovozli buyruqlar va Yahyaning javoblari hozircha rus tilida."
                        ))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    section(t("Голос", "Дауыс", "Ovoz")) {
                        Toggle(isOn: $model.voiceReplies) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(t("Отвечать голосом", "Дауыспен жауап беру", "Ovoz bilan javob berish"))
                                    .foregroundStyle(.white)
                                Text(t(
                                    "Яхья проговаривает ответы вслух.",
                                    "Яхья жауаптарын дауыстап айтады.",
                                    "Yahya javoblarini ovoz chiqarib aytadi."
                                ))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .tint(Color.jarvisCyan)

                        Divider().overlay(Color.jarvisCyan.opacity(0.08))

                        VStack(alignment: .leading, spacing: 8) {
                            Text(t("Голос Яхьи", "Яхьяның дауысы", "Yahyaning ovozi"))
                                .font(.subheadline)
                                .foregroundStyle(.white)

                            HStack(spacing: 8) {
                                ForEach(availableVoiceGenders, id: \.rawValue) { gender in
                                    voiceGenderButton(gender)
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(t("Скорость речи", "Сөйлеу жылдамдығы", "Nutq tezligi"))
                                    .font(.subheadline)
                                    .foregroundStyle(.white)
                                Spacer()
                                Text("\(Int((voiceRate / 0.5) * 100))%")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(Color.jarvisCyan.opacity(0.85))
                            }
                            Slider(value: $voiceRate, in: 0.35...0.65, step: 0.05)
                                .tint(Color.jarvisCyan)
                                .onChange(of: voiceRate) { _, _ in
                                    SettingsSync.shared.push(.voiceRate)
                                }
                            Text(t(
                                "Слева медленнее, справа быстрее. Выбор сразу применяется к ответам.",
                                "Сол жақта баяуырақ, оң жақта жылдамырақ. Таңдау жауаптарға бірден қолданылады.",
                                "Chapda sekinroq, oʻngda tezroq. Tanlov javoblarga darhol qoʻllanadi."
                            ))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Divider().overlay(Color.jarvisCyan.opacity(0.08))

                        VStack(alignment: .leading, spacing: 8) {
                            Text(t("Язык общения", "Сөйлесу тілі", "Muloqot tili"))
                                .font(.subheadline)
                                .foregroundStyle(.white)
                            HStack(spacing: 8) {
                                talkLanguageButton(.russian)
                                talkLanguageButton(.english)
                            }
                            Text(t(
                                "На этом языке Яхья слушает голос, отвечает и присылает уведомления. Имя всегда «Яхья» / «Yahya».",
                                "Осы тілде Яхья дауысты тыңдап, жауап береді және хабарламалар жібереді. Аты әрқашан «Яхья» / «Yahya».",
                                "Shu tilda Yahya ovozni tinglaydi, javob beradi va bildirishnomalar yuboradi. Ismi doim «Яхья» / «Yahya»."
                            ))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    section(t("ИИ", "ЖИ", "AI")) {
                        Toggle(isOn: $model.smartReplies) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(t("Умные ответы", "Ақылды жауаптар", "Aqlli javoblar"))
                                    .foregroundStyle(.white)
                                Text(t(
                                    "Не встроенную команду Яхья отправляет языковой модели и озвучивает её ответ.",
                                    "Кірістірілген команда болмаса, Яхья оны тілдік модельге жіберіп, жауабын дауыстап айтады.",
                                    "Oʻrnatilgan buyruq boʻlmasa, Yahya uni til modeliga yuborib, javobini ovoz chiqarib aytadi."
                                ))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .tint(Color.jarvisCyan)

                        Text(hasAIKey
                            ? t(
                                "Ключ ИИ сохранён: Яхья отвечает на любые вопросы.",
                                "ЖИ кілті сақталған: Яхья кез келген сұраққа жауап береді.",
                                "AI kaliti saqlangan: Yahya har qanday savolga javob beradi."
                            )
                            : t(
                                "Ключ ИИ не задан — без него Яхья отвечает только на встроенные команды. Ключ OpenAI можно создать на platform.openai.com/api-keys и ввести в приложении.",
                                "ЖИ кілті енгізілмеген — онсыз Яхья тек кірістірілген командаларға жауап береді. OpenAI кілтін platform.openai.com/api-keys сайтында жасап, қолданбаға енгізуге болады.",
                                "AI kaliti kiritilmagan — usiz Yahya faqat oʻrnatilgan buyruqlarga javob beradi. OpenAI kalitini platform.openai.com/api-keys saytida yaratib, ilovaga kiritish mumkin."
                            ))
                            .font(.caption)
                            .foregroundStyle(hasAIKey ? Color.secondary : Color.orange)
                    }

                    section("\(t("Намаз", "Намаз", "Namoz")) — \(PrayerTimesService.shared.cityName)") {
                        let service = PrayerTimesService.shared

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

                        Button {
                            showQiblaScreen = true
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "location.north.circle")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Color.jarvisCyan)
                                    .frame(width: 20)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(t("Кибла", "Қибла", "Qibla"))
                                        .font(.subheadline)
                                        .foregroundStyle(.white)
                                    Text(t("Компас и центральная мечеть", "Компас және орталық мешіт", "Kompas va markaziy masjid"))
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

                        if service.todayTimes.isEmpty {
                            Text(service.status)
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.8))
                        } else {
                            ForEach(service.todayTimes) { prayer in
                                HStack {
                                    Text(prayer.name)
                                        .font(.subheadline)
                                        .foregroundStyle(.white.opacity(0.9))
                                    Spacer()
                                    Text(prayerTimeText(prayer.date))
                                        .font(.subheadline.monospacedDigit())
                                        .foregroundStyle(Color.jarvisCyan)
                                }
                            }
                            Text(t(
                                "В начале каждого времени намаза придёт уведомление. В течение дня приходят хадисы из «Сахих аль-Бухари» — загружено \(service.hadithCount).",
                                "Әр намаз уақытының басында хабарлама келеді. Күн бойы «Сахих әл-Бұхари» хадистері жіберіледі — жүктелді \(service.hadithCount).",
                                "Har namoz vaqti boshlanganda bildirishnoma keladi. Kun davomida «Sahih al-Buxoriy» hadislari yuboriladi — yuklandi \(service.hadithCount)."
                            ))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Toggle(isOn: Binding(
                            get: { AdhanPlayer.shared.isEnabled },
                            set: { newValue in
                                AdhanPlayer.shared.isEnabled = newValue
                                Task { await PrayerTimesService.shared.refresh() }
                            }
                        )) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(t("Азан в момент намаза", "Намаз мезетінде азан", "Namoz vaqtida azon"))
                                    .foregroundStyle(.white)
                                Text(t(
                                    "Вместе с уведомлением прозвучит короткий азан, если телефон не в беззвучном режиме.",
                                    "Телефон дыбыссыз режимде болмаса, хабарламамен бірге қысқа азан естіледі.",
                                    "Telefon ovozsiz rejimda boʻlmasa, bildirishnoma bilan birga qisqa azon eshitiladi."
                                ))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .tint(Color.jarvisCyan)

                        Button {
                            AdhanPlayer.shared.toggle()
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: AdhanPlayer.shared.isPlaying ? "stop.fill" : "play.fill")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Color.jarvisCyan)
                                    .frame(width: 20)
                                Text(AdhanPlayer.shared.isPlaying
                                    ? t("Остановить", "Тоқтату", "Toʻxtatish")
                                    : t("Послушать", "Тыңдау", "Tinglash"))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                Spacer()
                            }
                            .padding(.top, 2)
                        }
                        .buttonStyle(.plain)

                        Button {
                            showPrayerScreen = true
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "moon.stars")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Color.jarvisCyan)
                                Text(t("Экран намаза", "Намаз экраны", "Namoz ekrani"))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.top, 4)
                        }
                        .buttonStyle(.plain)

                        Button {
                            showTasbihScreen = true
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "hands.sparkles")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Color.jarvisCyan)
                                Text(t("Тасбих", "Тасбих", "Tasbih"))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.top, 4)
                        }
                        .buttonStyle(.plain)

                        Button {
                            showNotificationsScreen = true
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "bell.badge")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Color.jarvisCyan)
                                Text(t("Уведомления", "Хабарламалар", "Bildirishnomalar"))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.top, 4)
                        }
                        .buttonStyle(.plain)
                    }

                    section(t("Виджет на главном экране", "Башкы экрандагы виджет", "Bosh ekrandagi vidjet")) {
                        ForEach(WidgetBridge.HomeWidgetKind.allCases) { kind in
                            widgetKindRow(kind)
                        }
                        Text(t(
                            "Виджет «Яхья» на главном экране показывает выбранный вид. Обновляется сам по расписанию намаза, а нажатие открывает нужный экран.",
                            "Башкы экрандагы «Яхья» виджеті таңдалған түрді көрсетеді. Намаз кестесі бойынша өзі жаңарады, ал басу қажетті экранды ашады.",
                            "Bosh ekrandagi «Yahya» vidjeti tanlangan turni koʻrsatadi. Namoz jadvali boʻyicha oʻzi yangilanadi, bosilganda esa kerakli ekranni ochadi."
                        ))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    section(t("Хадисы", "Хадистер", "Hadislar")) {
                        Toggle(isOn: Binding(
                            get: { PrayerTimesService.shared.favoritesOnlyHadiths },
                            set: { newValue in
                                PrayerTimesService.shared.favoritesOnlyHadiths = newValue
                                Task { await PrayerTimesService.shared.refresh() }
                            }
                        )) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(t(
                                    "Только избранные хадисы",
                                    "Тек таңдаулы хадистер",
                                    "Faqat tanlangan hadislar"
                                ))
                                    .foregroundStyle(.white)
                                Text(t(
                                    "Уведомления с хадисами берут текст только из избранного (если избранного нет — из всех).",
                                    "Хадистері бар хабарламалар мәтінді тек таңдаулылардан алады (таңдаулылар болмаса — барлығынан).",
                                    "Hadisli bildirishnomalar matnni faqat tanlanganlardan oladi (tanlanganlar boʻlmasa — barchasidan)."
                                ))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .tint(Color.jarvisCyan)

                        Button {
                            showHadithsScreen = true
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "books.vertical")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Color.jarvisCyan)
                                Text(t(
                                    "Все хадисы «Сахих аль-Бухари»",
                                    "«Сахих әл-Бұхари» хадистерінің бәрі",
                                    "«Sahih al-Buxoriy» hadislarining barchasi"
                                ))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .buttonStyle(.plain)

                        Button {
                            showFavoritesScreen = true
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "heart")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Color.jarvisCyan)
                                    .frame(width: 20)
                                Text(t("Избранное", "Таңдаулылар", "Tanlanganlar"))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.top, 2)
                        }
                        .buttonStyle(.plain)
                    }

                    section(t("Дуа", "Дұға", "Duo")) {
                        Button {
                            showDuasScreen = true
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "book.pages")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Color.jarvisCyan)
                                    .frame(width: 20)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(t("Дуа", "Дұға", "Duo"))
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                    Text(t("Из Корана и сунны", "Құран және сүннеттен", "Qurʼon va sunnatdan"))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .buttonStyle(.plain)
                    }

                    section(t("Данные", "Деректер", "Maʼlumotlar")) {
                        Button {
                            startExport()
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "square.and.arrow.up")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Color.jarvisCyan)
                                    .frame(width: 20)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(t("Экспорт данных", "Деректерді экспорттау", "Maʼlumotlarni eksport qilish"))
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                    Text(t(
                                        "Избранное, город и настройки в файл",
                                        "Таңдаулылар, қала және баптаулар файлға",
                                        "Tanlanganlar, shahar va sozlamalar faylga"
                                    ))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .buttonStyle(.plain)

                        Divider().overlay(Color.jarvisCyan.opacity(0.08))

                        Button {
                            showImporter = true
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "square.and.arrow.down")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Color.jarvisCyan)
                                    .frame(width: 20)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(t("Импорт данных", "Деректерді импорттау", "Maʼlumotlarni import qilish"))
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                    Text(t(
                                        "Восстановить избранное и настройки из файла",
                                        "Таңдаулылар мен баптауларды файлдан қалпына келтіру",
                                        "Tanlanganlar va sozlamalarni fayldan tiklash"
                                    ))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .buttonStyle(.plain)

                        if let dataMessage {
                            Text(dataMessage)
                                .font(.caption)
                                .foregroundStyle(Color.jarvisCyan.opacity(0.85))
                        }
                    }

                    section(t("О приложении", "Қолданба туралы", "Ilova haqida")) {
                        Button {
                            showAboutScreen = true
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "info.circle")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Color.jarvisCyan)
                                    .frame(width: 20)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(t("О Яхье", "Яхья туралы", "Yahya haqida"))
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                    Text(t("Версия и изменения", "Нұсқа және өзгерістер", "Versiya va oʻzgarishlar"))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.top, 2)
                        }
                        .buttonStyle(.plain)
                    }

                    section(t("Поддержать", "Колдоо", "Qoʻllab-quvvatlash")) {
                        Button {
                            showDonateScreen = true
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "heart.circle")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Color.jarvisCyan)
                                    .frame(width: 20)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(t("Поддержать Яхью", "Яхьяны колдоо", "Yahyani qoʻllab-quvvatlash"))
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                    Text(t("Пожертвование через СБП", "СБП аркылуу кайрымдуулук", "SBP orqali ehson"))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.top, 2)
                        }
                        .buttonStyle(.plain)

                        Button {
                            BezlikieSupport.open()
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "checkmark.shield.fill")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Color(red: 0.17, green: 0.84, blue: 0.34))
                                    .frame(width: 20)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(t("Помощь Безликим", "Безликимге көмөк", "Bezlikiyga yordam"))
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                    Text(t(
                                        "Пожертвование на обновление приложения «Безликие»",
                                        "«Безликие» колдонмосун жаңылоого кайрымдуулук",
                                        "«Bezlikie» ilovasini yangilashga ehson"
                                    ))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.top, 2)
                        }
                        .buttonStyle(.plain)
                    }

                    section(t("Как позвать", "Қалай шақыруға болады", "Qanday chaqirish mumkin")) {
                        Text(t(
                            "Скажите «Яхья» и сразу команду: «Яхья, фонарик». Если назвать только имя, я отвечу «Слушаю» и подожду команду несколько секунд.",
                            "«Яхья» деп, бірден команда айтыңыз: «Яхья, фонарик». Тек атын атасаңыз, мен «Тыңдап тұрмын» деп жауап беріп, команданы бірнеше секунд күтемін.",
                            "«Yahya» deb, darhol buyruq ayting: «Yahya, fonar». Faqat ismini aytsangiz, men «Tinglayapman» deb javob berib, buyruqni bir necha soniya kutaman."
                        ))
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.8))
                        Text(t(
                            "Слушаю только пока приложение открыто: iOS не даёт приложению доступ к микрофону в фоне.",
                            "Қолданба ашық тұрғанда ғана тыңдаймын: iOS қолданбаға микрофонды фонда пайдалануға рұқсат бермейді.",
                            "Faqat ilova ochiq turganda tinglayman: iOS ilovaga mikrofonni fonda ishlatishga ruxsat bermaydi."
                        ))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    section(t("Что я умею", "Не істей аламын", "Nima qila olaman")) {
                        Button {
                            showHelpScreen = true
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "questionmark.circle")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Color.jarvisCyan)
                                Text(t("Все команды", "Барлық командалар", "Barcha buyruqlar"))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.bottom, 4)
                        }
                        .buttonStyle(.plain)

                        command(t("Фонарик", "Фонарик", "Fonar"), "«Яхья, включи фонарик», «выключи фонарик»")
                        command(t("Экран", "Экран", "Ekran"), "«яркость ярче», «яркость тише», «яркость пятьдесят процентов»")
                        command(t("Звонок", "Қоңырау", "Qoʻngʻiroq"), "«позвони маме», «позвони 8 900 000 00 00»")
                        command(t("Приложения", "Қолданбалар", "Ilovalar"), "«открой настройки», «открой Telegram», «открой youtube.com»")
                        command(t("Команды", "Командалар", "Buyruqlar"), "«выполни команду Домой» — запускает вашу команду из приложения «Команды»")
                        command(t("Напоминания", "Еске салғыштар", "Eslatmalar"), "«напомни позвонить маме», «напомни через 10 минут выключить духовку»")
                        command(t("Таймер", "Таймер", "Taymer"), "«таймер на 5 минут»")
                        command(t("Поиск", "Іздеу", "Qidiruv"), "«найди рецепт борща»")
                        command(t("Погода", "Ауа райы", "Ob-havo"), "«какая погода» — сейчас и на завтра; «погода на неделю» — прогноз на 7 дней карточкой")
                        command(t("Брифинг", "Брифинг", "Brifing"), "«доброе утро» — погода, первое событие на сегодня и число напоминаний")
                        command(t("Встречи", "Кездесулер", "Uchrashuvlar"), "«встреча с Анной завтра в три» — покажу карточку и сохраню в календарь по «да»")
                        command(t("Сообщения", "Хабарламалар", "Xabarlar"), "«напиши маме, что буду поздно» — открою сообщение с готовым текстом и получателем")
                        command(t("Умный дом", "Ақылды үй", "Aqlli uy"), "«включи свет на кухне», «выключи всё», «запусти сцену Домой», «какие устройства дома»")
                        command(t("Экран намаза", "Намаз экраны", "Namoz ekrani"), "«открой намаз» — обратный отсчёт до намаза и хадис дня")
                        command(t("Время намаза", "Намаз уақыты", "Namoz vaqti"), "«когда намаз» — следующий намаз и через сколько минут; «время намаза» — все времена на сегодня")
                        command(t("Хадис дня", "Күннің хадисі", "Kunning hadisi"), "«Яхья, хадис» — покажу хадис дня из «Сахих аль-Бухари» с кнопкой «Поделиться»")
                        command(t("Хадисы", "Хадистер", "Hadislar"), "«открой хадисы» — список всех хадисов с поиском и избранным")
                        command(t("Избранное", "Таңдаулылар", "Tanlanganlar"), "«прочитай избранное» — Яхья прочитает избранный хадис вслух, повтор — следующий; «открой избранное» — экран избранных хадисов")
                        command(t("Дуа", "Дұға", "Duo"), "«открой дуа» — список дуа из Корана и сунны с поиском и избранным")
                        command(t("Телефон", "Телефон", "Telefon"), "«который час», «заряд батареи», «что ты умеешь»")
                        command(t("Повтори", "Қайтала", "Takrorla"), "«Яхья, повтори» — ещё раз озвучит и покажет последний ответ")
                    }

                    if let error = model.listener.errorMessage {
                        section(t("Доступ", "Рұқсат", "Ruxsat")) {
                            Text(error)
                                .font(.subheadline)
                                .foregroundStyle(.orange)
                            if canOpenSettings {
                                Button(t("Открыть Настройки", "Баптауларды ашу", "Sozlamalarni ochish")) {
                                    openSystemSettings()
                                }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color.jarvisCyan)
                            }
                        }
                    }

                    section(t("Про «Команды»", "«Командалар» туралы", "«Buyruqlar» haqida")) {
                        Text(t(
                            "iOS не разрешает приложению переключать Wi-Fi, Bluetooth, громкость и умный дом напрямую. Создайте команду в приложении «Команды» с любым именем, например «Домой», и скажите: «Яхья, выполни команду Домой».",
                            "iOS қолданбаға Wi-Fi, Bluetooth, дыбыс деңгейін және ақылды үйді тікелей ауыстыруға рұқсат бермейді. «Командалар» қолданбасында кез келген атаумен команда жасаңыз, мысалы «Домой», сосын айтыңыз: «Яхья, выполни команду Домой».",
                            "iOS ilovaga Wi-Fi, Bluetooth, ovoz balandligi va aqlli uyni toʻgʻridan-toʻgʻri almashtirishga ruxsat bermaydi. «Buyruqlar» ilovasida istalgan nom bilan buyruq yarating, masalan «Домой», soʻng ayting: «Яхья, выполни команду Домой»."
                        ))
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
                .padding(20)
            }
            .background(IslamicBackground())
            .navigationTitle(t("Настройки", "Баптаулар", "Sozlamalar"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(t("Готово", "Дайын", "Tayyor")) { dismiss() }
                        .foregroundStyle(Color.jarvisCyan)
                }
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showPrayerScreen) {
            PrayerScreenView()
        }
        .sheet(isPresented: $showCityPicker) {
            CityPickerView()
        }
        .sheet(isPresented: $showQiblaScreen) {
            QiblaScreenView(city: PrayerTimesService.shared.city)
        }
        .sheet(isPresented: $showHadithsScreen) {
            HadithsScreenView()
        }
        .sheet(isPresented: $showNotificationsScreen) {
            NotificationsScreenView()
        }
        .sheet(isPresented: $showFavoritesScreen) {
            FavoritesScreenView()
        }
        .sheet(isPresented: $showHelpScreen) {
            HelpScreenView()
        }
        .sheet(isPresented: $showTasbihScreen) {
            TasbihView()
        }
        .sheet(isPresented: $showDuasScreen) {
            DuaScreenView()
        }
        .sheet(isPresented: $showDonateScreen) {
            DonateView()
        }
        .sheet(isPresented: $showAboutScreen) {
            AboutView()
        }
        .fileExporter(
            isPresented: $showExporter,
            document: exportDocument,
            contentType: .json,
            defaultFilename: DataBackup.fileName
        ) { result in
            switch result {
            case .success:
                dataMessage = t("Данные сохранены в файл", "Деректер файлға сақталды", "Maʼlumotlar faylga saqlandi")
            case .failure:
                dataMessage = t("Не удалось сохранить файл", "Файлды сақтау мүмкін болмады", "Faylni saqlab boʻlmadi")
            }
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.json, .data]
        ) { result in
            handleImport(result)
        }
    }

    // MARK: - Data backup

    private func startExport() {
        guard let data = DataBackup.exportData() else {
            dataMessage = t("Не удалось подготовить данные", "Деректерді дайындау мүмкін болмады", "Maʼlumotlarni tayyorlab boʻlmadi")
            return
        }
        exportDocument = BackupDocument(data: data)
        showExporter = true
    }

    private func handleImport(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            guard let data = try? Data(contentsOf: url), DataBackup.importData(from: data) else {
                dataMessage = t("Не удалось прочитать файл", "Файлды оқу мүмкін болмады", "Faylni oʻqib boʻlmadi")
                return
            }
            widgetKind = WidgetBridge.kind
            dataMessage = t("Данные импортированы", "Деректер импортталды", "Maʼlumotlar import qilindi")
        case .failure:
            dataMessage = t("Не удалось прочитать файл", "Файлды оқу мүмкін болмады", "Faylni oʻqib boʻlmadi")
        }
    }

    private var availableVoiceGenders: [VoiceGender] {
        let genders = Set(AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix("ru") }
            .map { $0.gender })
        var result: [VoiceGender] = []
        if genders.contains(.female) { result.append(.female) }
        if genders.contains(.male) { result.append(.male) }
        return result.isEmpty ? [.female, .male] : result
    }

    private func voiceGenderButton(_ gender: VoiceGender) -> some View {
        let selected = voiceGender == gender.rawValue
        let title = gender == .female
            ? t("Женский", "Әйел", "Ayol")
            : t("Мужской", "Ер", "Erkak")
        return Button {
            voiceGender = gender.rawValue
            SettingsSync.shared.push(.voiceGender)
        } label: {
            Text(title)
                .font(.subheadline.weight(selected ? .semibold : .regular))
                .foregroundStyle(selected ? Color.jarvisBackground : Color.white.opacity(0.8))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(selected ? Color.jarvisCyan : Color.jarvisPanel, in: Capsule())
                .overlay(Capsule().stroke(Color.jarvisCyan.opacity(selected ? 0 : 0.2), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func talkLanguageButton(_ language: SpeechLanguage) -> some View {
        let selected = speechLanguage == language.rawValue
        return Button {
            guard speechLanguage != language.rawValue else { return }
            speechLanguage = language.rawValue
            SettingsSync.shared.push(.speechLanguage)
            NotificationBanner.register()
            Task { @MainActor in
                await PrayerTimesService.shared.refresh()
                if model.listener.isListening {
                    model.listener.stop()
                    await model.listener.start()
                }
            }
        } label: {
            Text(language.title)
                .font(.subheadline.weight(selected ? .semibold : .regular))
                .foregroundStyle(selected ? Color.jarvisBackground : Color.white.opacity(0.8))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(selected ? Color.jarvisCyan : Color.jarvisPanel, in: Capsule())
                .overlay(Capsule().stroke(Color.jarvisCyan.opacity(selected ? 0 : 0.2), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func widgetKindRow(_ kind: WidgetBridge.HomeWidgetKind) -> some View {
        let selected = widgetKind == kind
        return Button {
            WidgetBridge.kind = kind
            widgetKind = kind
        } label: {
            HStack(spacing: 10) {
                Image(systemName: widgetKindIcon(kind))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.jarvisCyan)
                    .frame(width: 20)
                VStack(alignment: .leading, spacing: 2) {
                    Text(widgetKindTitle(kind))
                        .font(.subheadline.weight(selected ? .semibold : .regular))
                        .foregroundStyle(selected ? Color.jarvisCyan : Color.white.opacity(0.9))
                    Text(widgetKindCaption(kind))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.jarvisCyan)
                }
            }
            .padding(.vertical, 2)
        }
        .buttonStyle(.plain)
    }

    private func widgetKindTitle(_ kind: WidgetBridge.HomeWidgetKind) -> String {
        switch kind {
        case .prayer: return t("Намаз и хадис", "Намаз және хадис", "Namoz va hadis")
        case .iftar: return t("Ифтар и сухур", "Ифтар және сухур", "Iftor va sahur")
        case .time: return t("Время намаза", "Намаз уақыты", "Namoz vaqti")
        }
    }

    private func widgetKindCaption(_ kind: WidgetBridge.HomeWidgetKind) -> String {
        switch kind {
        case .prayer:
            return t(
                "Обратный отсчёт до ближайшего намаза и хадис дня",
                "Ең жақын намазға дейінгі кері санақ және күннің хадисі",
                "Eng yaqin namozgacha teskari sanoq va kunning hadisi"
            )
        case .iftar:
            return t(
                "Обратный отсчёт до Магриба и до Фаджра",
                "Магриб және Фаджрға дейінгі кері санақ",
                "Magrib va Fajrgacha teskari sanoq"
            )
        case .time:
            return t(
                "Ближайший намаз, его время и город",
                "Ең жақын намаз, оның уақыты және қала",
                "Eng yaqin namoz, uning vaqti va shahar"
            )
        }
    }

    private func widgetKindIcon(_ kind: WidgetBridge.HomeWidgetKind) -> String {
        switch kind {
        case .prayer: return "moon.fill"
        case .iftar: return "hourglass"
        case .time: return "clock"
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .font(.system(size: 11, weight: .semibold))
                .tracking(1.5)
                .foregroundStyle(Color.jarvisCyan.opacity(0.7))
            VStack(alignment: .leading, spacing: 10, content: content)
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.jarvisPanel, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Color.jarvisCyan.opacity(0.12), lineWidth: 1)
                )
        }
    }

    private func open(_ string: String) {
        if let url = URL(string: string) {
            openURL(url)
        }
    }

    private func socialRow<Icon: View>(
        _ title: String,
        _ subtitle: String,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        HStack(spacing: 12) {
            icon()
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "arrow.up.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.jarvisCyan)
        }
    }

    private func command(_ title: String, _ example: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
            Text(example)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func prayerTimeText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Lang.locale
        formatter.timeZone = PrayerTimesService.shared.timeZone
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

struct InstagramBadge: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.996, green: 0.855, blue: 0.459),
                            Color(red: 0.98, green: 0.494, blue: 0.118),
                            Color(red: 0.839, green: 0.161, blue: 0.463),
                            Color(red: 0.588, green: 0.184, blue: 0.749)
                        ],
                        startPoint: .bottomLeading,
                        endPoint: .topTrailing
                    )
                )
                .frame(width: 34, height: 34)
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .stroke(Color.white, lineWidth: 1.6)
                .frame(width: 19, height: 19)
            Circle()
                .stroke(Color.white, lineWidth: 1.6)
                .frame(width: 8, height: 8)
            Circle()
                .fill(Color.white)
                .frame(width: 3, height: 3)
                .offset(x: 7, y: -7)
        }
    }
}

struct WhatsAppBadge: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.36, green: 0.92, blue: 0.46),
                            Color(red: 0.145, green: 0.827, blue: 0.4),
                            Color(red: 0.11, green: 0.66, blue: 0.32)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            Circle()
                .stroke(Color.white, lineWidth: 2.2)
                .frame(width: 23.2, height: 23.2)
                .offset(y: -0.7)
            WhatsAppTail()
                .fill(Color.white)
            WhatsAppHandset()
                .fill(Color.white)
        }
        .frame(width: 34, height: 34)
    }
}

private struct WhatsAppTail: Shape {
    func path(in rect: CGRect) -> Path {
        let s = rect.width / 34
        var path = Path()
        path.move(to: CGPoint(x: 5.95 * s, y: 28.2 * s))
        path.addLine(to: CGPoint(x: 6.95 * s, y: 22.1 * s))
        path.addLine(to: CGPoint(x: 13.0 * s, y: 27.2 * s))
        path.closeSubpath()
        return path
    }
}

private struct WhatsAppHandset: Shape {
    func path(in rect: CGRect) -> Path {
        let s = rect.width / 24
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: x * s, y: y * s)
        }
        var path = Path()
        path.move(to: p(9.1, 8.7))
        path.addCurve(to: p(9.9, 8.2), control1: p(9.3, 8.3), control2: p(9.6, 8.2))
        path.addLine(to: p(10.3, 8.2))
        path.addCurve(to: p(10.8, 8.6), control1: p(10.5, 8.2), control2: p(10.7, 8.3))
        path.addLine(to: p(11.4, 9.9))
        path.addCurve(to: p(11.2, 10.6), control1: p(11.5, 10.2), control2: p(11.4, 10.4))
        path.addLine(to: p(10.8, 11.0))
        path.addCurve(to: p(12.8, 13.0), control1: p(11.2, 11.9), control2: p(11.9, 12.6))
        path.addLine(to: p(13.2, 12.6))
        path.addCurve(to: p(13.9, 12.4), control1: p(13.4, 12.4), control2: p(13.6, 12.3))
        path.addLine(to: p(15.2, 13.0))
        path.addCurve(to: p(15.6, 13.5), control1: p(15.5, 13.1), control2: p(15.6, 13.3))
        path.addLine(to: p(15.6, 13.9))
        path.addCurve(to: p(15.1, 14.6), control1: p(15.6, 14.2), control2: p(15.5, 14.5))
        path.addCurve(to: p(13.5, 14.7), control1: p(14.6, 14.8), control2: p(14.0, 14.9))
        path.addCurve(to: p(8.6, 9.8), control1: p(11.1, 14.1), control2: p(9.2, 12.2))
        path.addCurve(to: p(8.7, 8.2), control1: p(8.4, 9.3), control2: p(8.5, 8.7))
        path.closeSubpath()
        return path
    }
}

#Preview {
    SettingsView(model: JarvisViewModel())
}
