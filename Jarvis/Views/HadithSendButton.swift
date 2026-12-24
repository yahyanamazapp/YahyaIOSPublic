//
//  HadithSendButton.swift
//  Jarvis
//
//  Кнопка «Отправить…» рядом с «Поделиться» в карточке хадиса:
//  выбирает контакт и открывает окно нового сообщения с текстом хадиса.
//

import SwiftUI

struct HadithSendButton: View {

    let hadith: String

    @State private var showPicker = false
    @State private var picked: ContactLookup.Match?
    @AppStorage(appLanguageKey) private var lang = AppLanguage.russian.rawValue

    private func t(_ ru: String, _ kk: String, _ uz: String) -> String {
        Lang.tr(lang, ru, kk, uz)
    }

    var body: some View {
        Button {
            picked = nil
            showPicker = true
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "paperplane")
                    .font(.system(size: 12, weight: .semibold))
                Text(t("Отправить…", "Жіберу…", "Yuborish…"))
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(Color.jarvisCyan)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.jarvisCyan.opacity(0.12), in: Capsule())
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showPicker, onDismiss: sendIfPicked) {
            ContactPickerView(hadith: hadith) { contact in
                picked = contact
            }
        }
    }

    private func sendIfPicked() {
        guard let contact = picked else { return }
        picked = nil
        let draft = MessageDraft(
            recipients: [contact.phone],
            body: "«\(hadith)» — \(hadithSource(hadith))"
        )
        // Ждём, пока закроется выбор контакта, и открываем окно нового сообщения.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            Task { @MainActor in
                MessageComposer.present(draft)
            }
        }
    }
}
