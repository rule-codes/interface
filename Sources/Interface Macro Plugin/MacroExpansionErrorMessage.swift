import SwiftSyntaxMacros

extension MacroExpansionErrorMessage {
    init(refusing reason: String) {
        self.init(reason)
    }
}
