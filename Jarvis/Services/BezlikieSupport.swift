//
//  BezlikieSupport.swift
//  Jarvis
//
//  Кнопка «Помощь Безликим»: открывает приложение «Безликие» (его сбор),
//  а если приложения нет — страницу для скачивания.
//

import Foundation
import UIKit

enum BezlikieSupport {

    static let fundraiserURL = URL(string: "https://m.bezlikie.com/app/1XvLoSMKHG5uv2Wf7")!
    static let downloadURL = URL(
        string: "http://bezlikie.com/?utm_source=ig&utm_medium=social&utm_content=link_in_bio&fbclid=PAb21jcAWaGLhleHRuA2FlbQIxMQBwZG9mAnNydGMGYXBwX2lkDzU2NzA2NzM0MzM1MjQyNwABp8GgxXy4qcrpmDJDThHPSj5yqFW3f--g_NCdn7ZByJSHhSUx1wiOFVtb5kpQ_aem_m0Jrhpb37KCuYbLn2ddT4g"
    )!

    static func open() {
        // Универсальная ссылка m.bezlikie.com: если приложение установлено,
        // iOS откроет его, иначе — страницу в браузере. Если не открылось — на скачивание.
        UIApplication.shared.open(fundraiserURL, options: [:]) { success in
            if !success {
                DispatchQueue.main.async {
                    UIApplication.shared.open(downloadURL)
                }
            }
        }
    }
}
