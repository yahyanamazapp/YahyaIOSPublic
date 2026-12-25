import SwiftUI

struct SponsorLink: Decodable, Identifiable {
    let title: String
    let url: String

    var id: String { title + "|" + url }
}

struct Sponsor: Decodable, Identifiable {
    let name: String
    let phone: String?
    let address: String?
    let links: [SponsorLink]

    var id: String { name + "|" + links.map(\.url).joined(separator: ",") }
}

enum SponsorsStore {
    static func load() -> [Sponsor] {
        guard let file = Bundle.main.url(forResource: "sponsors", withExtension: "json"),
              let data = try? Data(contentsOf: file),
              let list = try? JSONDecoder().decode([Sponsor].self, from: data)
        else { return [] }
        return list
    }
}

struct SponsorsSection: View {
    @Environment(\.openURL) private var openURL
    @AppStorage(appLanguageKey) private var lang = AppLanguage.russian.rawValue
    private let sponsors = SponsorsStore.load()
    @State private var expandedId: String?

    private func t(_ ru: String, _ kk: String, _ uz: String) -> String {
        Lang.tr(lang, ru, kk, uz)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(t("Спонсоры", "Демеушілер", "Homiylar").uppercased())
                .font(.system(size: 11, weight: .semibold))
                .tracking(1.5)
                .foregroundStyle(Color.jarvisCyan.opacity(0.7))

            VStack(alignment: .leading, spacing: 12) {
                if sponsors.isEmpty {
                    Text(t(
                        "Пока нет спонсоров — станьте первым!",
                        "Әзірге демеушілер жоқ — бірінші болыңыз!",
                        "Hozircha homiylar yoʻq — birinchi boʻling!"
                    ))
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.8))
                } else {
                    ForEach(sponsors) { sponsor in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 10) {
                                Button {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        expandedId = expandedId == sponsor.id ? nil : sponsor.id
                                    }
                                } label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: "heart.fill")
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(Color.jarvisCyan)
                                        Text(sponsor.name)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.white)
                                        Spacer()
                                        Image(systemName: expandedId == sponsor.id ? "chevron.down" : "chevron.right")
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(.secondary)
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                ForEach(sponsor.links) { link in
                                    Button {
                                        open(link.url)
                                    } label: {
                                        linkBadge(link.title)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            if expandedId == sponsor.id {
                                if let phone = sponsor.phone, !phone.isEmpty {
                                    Button {
                                        openPhone(phone)
                                    } label: {
                                        detailRow(
                                            title: t("Телефон", "Телефон", "Telefon"),
                                            value: phone,
                                            valueColor: Color.jarvisCyan
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                                if let address = sponsor.address, !address.isEmpty {
                                    detailRow(
                                        title: t("Адрес", "Мекенжай", "Manzil"),
                                        value: address,
                                        valueColor: .white.opacity(0.85)
                                    )
                                }
                            }
                        }
                    }
                }

                Divider()
                    .overlay(Color.jarvisCyan.opacity(0.12))

                Text(t(
                    "Хотите стать спонсором? Напишите нам:",
                    "Демеуші болғыңыз келе ме? Бізге жазыңыз:",
                    "Homiylik qilmoqchimisiz? Bizga yozing:"
                ))
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack(spacing: 10) {
                    Button {
                        open("https://ig.me/m/yahya.namaz.app")
                    } label: {
                        InstagramBadge()
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(t("Написать в Instagram", "Instagram арқылы жазу", "Instagram orqali yozish"))

                    Button {
                        open("https://wa.me/79019198008")
                    } label: {
                        WhatsAppBadge()
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(t("Написать в WhatsApp", "WhatsApp арқылы жазу", "WhatsApp orqali yozish"))
                }
                .padding(.top, 2)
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

    private func detailRow(title: String, value: String, valueColor: Color) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(.secondary)
            Spacer(minLength: 8)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(valueColor)
                .multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(Color.black.opacity(0.22), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    @ViewBuilder
    private func linkBadge(_ title: String) -> some View {
        let lower = title.lowercased()
        if lower.contains("instagram") {
            InstagramBadge()
                .scaleEffect(0.68)
                .frame(width: 24, height: 24)
        } else if lower.contains("whatsapp") {
            WhatsAppBadge()
                .scaleEffect(0.68)
                .frame(width: 24, height: 24)
        } else {
            Image(systemName: "arrow.up.right.circle.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.jarvisCyan)
        }
    }

    private func open(_ string: String) {
        if let url = URL(string: string) {
            openURL(url)
        }
    }

    private func openPhone(_ phone: String) {
        let digits = phone.filter { $0.isNumber || $0 == "+" }
        if let url = URL(string: "tel:" + digits) {
            openURL(url)
        }
    }
}
