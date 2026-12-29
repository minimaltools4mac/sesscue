import Foundation

/// Deutsch auf deutsch eingestellten Macs, überall sonst Englisch. Gilt auch, wenn die Sprache nur für diese App gewählt ist.
public let deutsch = Bundle.main.preferredLocalizations.first?.hasPrefix("de") == true
public func t(_ de: String, _ en: String) -> String { deutsch ? de : en }
