import SwiftUI

struct SponsorLink: Decodable, Identifiable {
    let title: String
    let url: String

    var id: String { title + "|" + url }
}

struct Sponsor: Decodable, Identifiable {
    let name: String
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
                        HStack(spacing: 10) {
                            Image(systemName: "heart.fill")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Color.jarvisCyan)
                            Text(sponsor.name)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                            Spacer()
                            ForEach(sponsor.links) { link in
                                Button {
                                    open(link.url)
                                } label: {
                                    linkBadge(link.title)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                Divider()
                    .overlay(Color.jarvisCyan.opacity(0.12))

                Text(t(
                    "Хотите стать спонсором? Напишите нам в Instagram или WhatsApp.",
                    "Демеуші болғыңыз келе ме? Бізге Instagram немесе WhatsApp арқылы жазыңыз.",
                    "Homiylik qilmoqchimisiz? Bizga Instagram yoki WhatsApp orqali yozing."
                ))
                    .font(.caption)
                    .foregroundStyle(.secondary)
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
}
