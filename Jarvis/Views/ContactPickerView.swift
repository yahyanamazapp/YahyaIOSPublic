//
//  ContactPickerView.swift
//  Jarvis
//
//  Выбор контакта для отправки хадиса: список контактов с номером
//  и поиск по имени.
//

import SwiftUI

struct ContactPickerView: View {

    let hadith: String
    let onPick: (ContactLookup.Match) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var isTyping = false
    @State private var contacts: [ContactLookup.Match] = []
    @State private var isLoading = true
    @State private var isDenied = false
    @AppStorage(appLanguageKey) private var lang = AppLanguage.russian.rawValue

    private func t(_ ru: String, _ kk: String, _ uz: String) -> String {
        Lang.tr(lang, ru, kk, uz)
    }

    private var filtered: [ContactLookup.Match] {
        let words = query
            .lowercased()
            .replacingOccurrences(of: "ё", with: "е")
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)
        guard !words.isEmpty else { return contacts }
        return contacts.filter { contact in
            let name = contact.name.lowercased().replacingOccurrences(of: "ё", with: "е")
            return words.allSatisfy { name.contains($0) }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                IslamicBackground()

                VStack(spacing: 0) {
                    searchField
                        .padding(.horizontal, 20)
                        .padding(.top, 8)

                    ScrollView {
                        LazyVStack(spacing: 0) {
                            let list = filtered
                            if isLoading {
                                Text(t("Загрузка…", "Жүктелуде…", "Yuklanmoqda…"))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .padding(.top, 32)
                            } else if isDenied {
                                Text(t(
                                    "Нет доступа к контактам. Включите его в Настройках.",
                                    "Контактыларға рұқсат жоқ. Оны Баптауларда қосыңыз.",
                                    "Kontaktlarga ruxsat yoʻq. Uni Sozlamalarda yoqing."
                                ))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.top, 32)
                                    .padding(.horizontal, 24)
                            } else if list.isEmpty {
                                Text(contacts.isEmpty
                                    ? t("Нет контактов с номером телефона.", "Телефон нөмірі бар контактылар жоқ.", "Telefon raqami bor kontaktlar yoʻq.")
                                    : t("Никого не нашёл по имени.", "Аты бойынша ешкім табылмады.", "Ism boʻyicha hech kim topilmadi."))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.top, 32)
                                    .padding(.horizontal, 24)
                            } else {
                                ForEach(Array(list.enumerated()), id: \.element.id) { index, contact in
                                    contactRow(contact)
                                    if index < list.count - 1 {
                                        Divider()
                                            .overlay(Color.jarvisCyan.opacity(0.08))
                                            .padding(.horizontal, 16)
                                    }
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)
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
            .navigationTitle(t("Кому отправить", "Кімге жіберу", "Kimga yuborish"))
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
            await loadContacts()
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
                    Text(query.isEmpty
                        ? t("Поиск по имени…", "Аты бойынша іздеу…", "Ism boʻyicha qidirish…")
                        : query)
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

    private func contactRow(_ contact: ContactLookup.Match) -> some View {
        Button {
            onPick(contact)
            dismiss()
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(contact.name)
                        .font(.body)
                        .foregroundStyle(.white.opacity(0.92))
                        .lineLimit(1)
                    Text(contact.phone)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .buttonStyle(.plain)
    }

    private func loadContacts() async {
        guard isLoading else { return }
        do {
            contacts = try await ContactLookup.allContacts()
        } catch {
            isDenied = true
        }
        isLoading = false
    }
}

#Preview {
    ContactPickerView(hadith: "Поистине, дела оцениваются по намерениям.") { _ in }
}
