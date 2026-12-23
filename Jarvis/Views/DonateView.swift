//
//  DonateView.swift
//  Jarvis
//
//  Экран «Поддержать»: пожертвование через СБП.
//

import SwiftUI
import UIKit

enum AdamDonation {
    /// Ссылка СБП из приложения банка (СБП по ссылке или QR). Замените на свою.
    static let sbpLink = "https://qr.nspk.ru/REPLACE_ME"
    /// Телефон для перевода по СБП.
    static let sbpPhone = "+7 900 000-00-00"
}

struct DonateView: View {

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @AppStorage(appLanguageKey) private var lang = AppLanguage.russian.rawValue
    @State private var copied = false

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

                        Text(t("Поддержать Адама", "Адамды колдоо", "Adamni qoʻllab-quvvatlash"))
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

                        Text(t("Телефон для СБП:", "СБП үчүн телефон:", "SBP uchun telefon:"))
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Button {
                            UIPasteboard.general.string = AdamDonation.sbpPhone
                            copied = true
                        } label: {
                            Text(copied
                                ? t("Скопировано", "Көчүрүлдү", "Nusxa olindi")
                                : AdamDonation.sbpPhone)
                                .font(.subheadline.monospacedDigit().weight(.semibold))
                                .foregroundStyle(copied ? Color.jarvisCyan : Color.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color.jarvisPanel, in: Capsule())
                                .overlay(Capsule().stroke(Color.jarvisCyan.opacity(0.25), lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        Text(t(
                            "В приложении банка выберите перевод по СБП на этот номер.",
                            "Банк колдонмосунан ушул номерге СБП аркылуу которууну тандаңыз.",
                            "Bank ilovasida ushbu raqamga SBP orqali oʻtkazmani tanlang."
                        ))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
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
}

#Preview {
    DonateView()
}
