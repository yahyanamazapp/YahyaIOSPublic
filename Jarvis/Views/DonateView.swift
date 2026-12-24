//
//  DonateView.swift
//  Jarvis
//
//  Экран «Поддержать»: пожертвование через СБП.
//

import SwiftUI

enum AdamDonation {
    /// Ссылка СБП из приложения банка (СБП по ссылке или QR). Замените на свою.
    static let sbpLink = "https://qr.nspk.ru/REPLACE_ME"
}

struct DonateView: View {

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @AppStorage(appLanguageKey) private var lang = AppLanguage.russian.rawValue

    private func t(_ ru: String, _ kk: String, _ uz: String) -> String {
        Lang.tr(lang, ru, kk, uz)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                IslamicBackground()

                ScrollView {
                    VStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(Color.jarvisCyan.opacity(0.12))
                                .frame(width: 72, height: 72)
                            Image(systemName: "moon.fill")
                                .font(.system(size: 28, weight: .semibold))
                                .foregroundStyle(Color.jarvisCyan)
                                .rotationEffect(.degrees(-20))
                        }
                        .padding(.top, 10)

                        Text(t("Поддержать Яхью", "Яхьяны қолдау", "Yahyani qoʻllab-quvvatlash"))
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(.white)

                        Text(t(
                            "Пожертвование через СБП — откройте ссылку и оплатите в приложении банка.",
                            "СБП аркылуу кайрымдуулук — шилтемени ачып, банк колдонмосунан төлөңүз.",
                            "SBP orqali ehson — havolani ochib, bank ilovasida toʻlov qiling."
                        ))
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.75))
                            .multilineTextAlignment(.center)

                        Button {
                            if let url = URL(string: AdamDonation.sbpLink) {
                                openURL(url)
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 14, weight: .semibold))
                                Text(t("Открыть СБП", "СБП ачуу", "SBP ochish"))
                                    .font(.subheadline.weight(.semibold))
                            }
                            .foregroundStyle(Color.jarvisBackground)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.jarvisCyan, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 4)

                        bezlikieCard

                        SponsorsSection()
                            .padding(.top, 8)
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 28)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle(t("Поддержать", "Колдоо", "Qoʻllab-quvvatlash"))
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

    private var bezlikieCard: some View {
        let green = Color(red: 0.17, green: 0.84, blue: 0.34)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: "checkmark.shield.fill")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(green)
                VStack(alignment: .leading, spacing: 2) {
                    Text(t("ПОМОЩЬ БЕЗЛИКИМ", "БЕЗЛИКИМГЕ КӨМЕК", "BEZLIKIYGA YORDAM"))
                        .font(.system(size: 11, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(green)
                    Text(t("Пожертвование Безликим", "Безликимге кайрымдуулук", "Bezlikiyga ehson"))
                        .font(.headline)
                        .foregroundStyle(.white)
                }
            }
            Text(t(
                "«Безликие» — благотворительная платформа: проверенные сборы и отчёты. Поддержите обновление приложения, чтобы помощь доходила до тех, кто в ней нуждается.",
                "«Безликие» — кайрымдуулук платформасы: текшерилген жыйымдар жана отчеттор. Колдонмону жаңылоону колдоп, жардамга муктаж болгондорго жеткирүүгө жардам бериңиз.",
                "«Bezlikie» — xayriya platformasi: tekshirilgan yigʻimlar va hisobotlar. Ilovani yangilashni qoʻllab-quvvatlab, yordamga muhtojlarga yordam yetkazishga hissa qoʻshing."
            ))
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.75))
            Button {
                BezlikieSupport.open()
            } label: {
                HStack(spacing: 8) {
                    Text(t("Пожертвовать", "Кайрымдуулук кылуу", "Ehson qilish"))
                        .font(.subheadline.weight(.bold))
                    Image(systemName: "arrow.right")
                        .font(.system(size: 13, weight: .bold))
                }
                .foregroundStyle(Color(red: 0.02, green: 0.08, blue: 0.04))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(green, in: Capsule())
            }
            .buttonStyle(.plain)
            Text(t(
                "Откроется приложение «Безликие», а если его нет — страница для скачивания.",
                "«Безликие» колдонмосу ачылат, эгер жок болсо — жүктөп алуу барагы.",
                "«Bezlikie» ilovasi ochiladi, agar u boʻlmasa — yuklab olish sahifasi."
            ))
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.45))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color(red: 0.03, green: 0.06, blue: 0.04),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(green.opacity(0.35), lineWidth: 1)
        )
    }
}

#Preview {
    DonateView()
}
