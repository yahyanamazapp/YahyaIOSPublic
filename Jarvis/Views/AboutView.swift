import SwiftUI

struct AboutView: View {

    @Environment(\.dismiss) private var dismiss
    @AppStorage(appLanguageKey) private var lang = AppLanguage.russian.rawValue
    @State private var showFeatures = false
    @State private var showChanges = false

    private let sponsors = SponsorsStore.load()

    private func t(_ ru: String, _ kk: String, _ uz: String) -> String {
        Lang.tr(lang, ru, kk, uz)
    }

    private var versionText: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
        return build.isEmpty ? short : "\(short) (\(build))"
    }

    private var sponsorNames: String {
        sponsors.map(\.name).filter { !$0.isEmpty }.joined(separator: ", ")
    }

    private var features: [String] {
        [
            t("Время намаза и обратный отсчёт", "Намаз уақыты және кері санақ", "Namoz vaqti va teskari sanoq"),
            t("Хадисы, избранное и отправка", "Хадистер, таңдаулылар және жіберу", "Hadislar, tanlanganlar va yuborish"),
            t("Тасбих", "Тасбих", "Tasbih"),
            t("Дуа из Корана и сунны", "Құран және сүннет дұғалары", "Qurʼon va sunnat duolari"),
            t("Погода и прогноз", "Ауа райы және болжам", "Ob-havo va prognoz"),
            t("Голосовые команды и ИИ-ответы", "Дауыстық командалар және ЖИ жауаптары", "Ovozli buyruqlar va AI javoblari"),
            t("Умный дом", "Ақылды үй", "Aqlli uy"),
            t("Уведомления и напоминания", "Хабарламалар және еске салулар", "Bildirishnomalar va eslatmalar"),
            t("Виджеты и экран блокировки", "Виджеттер және құлып экраны", "Vidjetlar va qulflash ekrani"),
        ]
    }

    private var changes: [String] {
        [
            t("Расписание намаза отправляется карточкой", "Намаз кестесі карточкамен жіберіледі", "Namoz jadvali kartochka bilan yuboriladi"),
            t("Дуа можно отправить фото или видео с озвучкой", "Дұғаны дыбыспен фото немесе видео ретінде жіберуге болады", "Duoni ovozli foto yoki video qilib yuborish mumkin"),
            t("Дуа теперь озвучивают чтецы", "Дұғаларды енді қарилар оқиды", "Duolarni endi qorilar oʻqiydi"),
            t("Карточка спонсора «Кафе Zeytun» с телефоном и адресом", "«Кафе Zeytun» демеушісінің телефоны мен мекенжайы бар карточкасы", "«Kafe Zeytun» homiysining telefoni va manzili bilan kartochkasi"),
            t("Иконки Instagram и WhatsApp в фирменных цветах", "Instagram және WhatsApp белгішелері фирмалық түстерде", "Instagram va WhatsApp belgilari brend ranglarida"),
            t("Связь со спонсором через Instagram и WhatsApp", "Демеушімен Instagram және WhatsApp арқылы байланыс", "Homiy bilan Instagram va WhatsApp orqali aloqa"),
            t("Раздел «Дуа» на месте «Поддержать»", "«Қолдау» орнындағы «Дұға» бөлімі", "«Qoʻllab-quvvatlash» oʻrnida «Duo» boʻlimi"),
            t("Раздел «Спонсоры» на экране «Поддержать»", "«Қолдау» экранындағы «Демеушілер» бөлімі", "«Qoʻllab-quvvatlash» ekranida «Homiylar» boʻlimi"),
            t("Напоминание о пятничной молитве", "Жұма намазын еске салу", "Juma namozini eslatish"),
            t("Ссылки Instagram и WhatsApp", "Instagram және WhatsApp сілтемелері", "Instagram va WhatsApp havolalari"),
            t("Экран «Поддержать» без номера СБП", "«Қолдау» экраны СБП нөмірінсіз", "«Qoʻllab-quvvatlash» ekrani SBP raqamisiz"),
            t("Настройки и избранное", "Баптаулар және таңдаулылар", "Sozlamalar va tanlanganlar"),
            t("Интро при запуске", "Іске қосылғандағы интро", "Ishga tushganda intro"),
        ]
    }

    var body: some View {
        NavigationStack {
            ZStack {
                IslamicBackground()

                ScrollView {
                    VStack(spacing: 16) {
                        VStack(spacing: 10) {
                            ZStack {
                                Circle()
                                    .fill(Color.jarvisCyan.opacity(0.12))
                                    .frame(width: 72, height: 72)
                                Image(systemName: "moon.fill")
                                    .font(.system(size: 28, weight: .semibold))
                                    .foregroundStyle(Color.jarvisCyan)
                                    .rotationEffect(.degrees(-20))
                            }
                            Text(t("Яхья", "Яхья", "Yahya"))
                                .font(.title2.weight(.semibold))
                                .foregroundStyle(.white)
                            Text("\(t("Версия", "Нұсқа", "Versiya")) \(versionText)")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(Color.jarvisCyan)
                            Text(t(
                                "Яхья — мусульманский голосовой помощник: намаз, хадисы, тасбих, погода, умный дом и ИИ-ответы.",
                                "Яхья — мұсылман дауыстық көмекшісі: намаз, хадистер, тасбих, ауа райы, ақылды үй және ЖИ жауаптары.",
                                "Yahya — musulmon ovozli yordamchisi: namoz, hadislar, tasbih, ob-havo, aqlli uy va AI javoblari."
                            ))
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.75))
                                .multilineTextAlignment(.center)
                        }
                        .padding(18)
                        .frame(maxWidth: .infinity)
                        .background(Color.jarvisPanel, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(Color.jarvisCyan.opacity(0.12), lineWidth: 1)
                        )

                        VStack(alignment: .leading, spacing: 0) {
                            disclosureRow(
                                t("Что умеет", "Не істей алады", "Nima qila oladi"),
                                isOpen: $showFeatures
                            ) {
                                bulletList(features)
                            }
                            Divider()
                                .overlay(Color.jarvisCyan.opacity(0.10))
                            disclosureRow(
                                t("Список изменений", "Өзгерістер тізімі", "Oʻzgarishlar roʻyxati"),
                                isOpen: $showChanges
                            ) {
                                bulletList(changes)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.jarvisPanel, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(Color.jarvisCyan.opacity(0.12), lineWidth: 1)
                        )

                        VStack(spacing: 8) {
                            Text(t("Спасибо спонсорам", "Демеушілерге рақмет", "Homiylarga rahmat"))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Color.jarvisCyan)
                            Text(sponsorNames.isEmpty
                                ? t(
                                    "Спасибо всем, кто поддерживает Яхью!",
                                    "Яхьяды қолдайтындардың барлығына рақмет!",
                                    "Yahyani qoʻllab-quvvatlagan barchaga rahmat!"
                                )
                                : sponsorNames)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity)
                        .background(Color.jarvisPanel, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(Color.jarvisCyan.opacity(0.12), lineWidth: 1)
                        )
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 12)
                    .padding(.bottom, 28)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle(t("О Яхье", "Яхья туралы", "Yahya haqida"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(t("Готово", "Даяр", "Tayyor")) { dismiss() }
                        .foregroundStyle(Color.jarvisCyan)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func disclosureRow<Content: View>(
        _ title: String,
        isOpen: Binding<Bool>,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isOpen.wrappedValue.toggle()
                }
            } label: {
                HStack(spacing: 10) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    Spacer()
                    Image(systemName: isOpen.wrappedValue ? "chevron.down" : "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(16)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isOpen.wrappedValue {
                content()
                    .padding(.horizontal, 16)
                    .padding(.bottom, 14)
            }
        }
    }

    private func bulletList(_ items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            ForEach(items, id: \.self) { item in
                HStack(alignment: .top, spacing: 8) {
                    Text("•")
                        .foregroundStyle(Color.jarvisCyan)
                    Text(item)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.8))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

#Preview {
    AboutView()
}
