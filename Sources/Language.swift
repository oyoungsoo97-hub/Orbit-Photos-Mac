import Foundation
import os

enum Language: String, CaseIterable {
    case en, de, ko
    var name: String {
        switch self { case .en: return "English"; case .de: return "Deutsch"; case .ko: return "한국어" }
    }
    var locale: Locale { Locale(identifier: rawValue) }

    // Orbit always starts in English until the user explicitly chooses a language.
    static let preference = "orbitLanguage"
    static func preferred(in defaults: UserDefaults) -> Self {
        defaults.string(forKey: preference).flatMap(Self.init(rawValue:)) ?? .en
    }
    private static let choice = OSAllocatedUnfairLock(initialState: preferred(in: .standard))
    static var current: Self {
        get { choice.withLock { $0 } }
        set { choice.withLock { $0 = newValue } }
    }
}

func tr(_ en: @autoclosure () -> String, _ de: @autoclosure () -> String, _ ko: @autoclosure () -> String) -> String {
    switch Language.current { case .en: return en(); case .de: return de(); case .ko: return ko() }
}
