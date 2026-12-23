//
//  MessageComposer.swift
//  Jarvis
//
//  Opens the new-message window with the recipient and the text
//  already filled in, so only «Отправить» is left to tap.
//

import MessageUI
import UIKit

struct MessageDraft: Identifiable {
    let id = UUID()
    let recipients: [String]
    let body: String
}

@MainActor
enum MessageComposer {

    /// Presents the compose window, or the Messages app when the compose
    /// window is not available on this device.
    static func present(_ draft: MessageDraft) {
        guard MFMessageComposeViewController.canSendText() else {
            openMessagesApp(draft)
            return
        }
        guard let presenter = topViewController() else { return }

        let composer = MFMessageComposeViewController()
        composer.recipients = draft.recipients
        composer.body = draft.body
        composer.messageComposeDelegate = Delegate.shared
        presenter.present(composer, animated: true)
    }

    private static func openMessagesApp(_ draft: MessageDraft) {
        let phone = draft.recipients.first?.filter { "+0123456789".contains($0) } ?? ""
        let encoded = draft.body.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        guard let url = URL(string: "sms:\(phone)&body=\(encoded)") else { return }
        UIApplication.shared.open(url)
    }

    private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first
        guard let window = scene?.windows.first(where: { $0.isKeyWindow }) ?? scene?.windows.first else {
            return nil
        }
        var top = window.rootViewController
        while let presented = top?.presentedViewController {
            top = presented
        }
        return top
    }

    private final class Delegate: NSObject, MFMessageComposeViewControllerDelegate {
        static let shared = Delegate()

        func messageComposeViewController(_ controller: MFMessageComposeViewController, didFinishWith result: MessageComposeResult) {
            controller.dismiss(animated: true)
        }
    }
}
