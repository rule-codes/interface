import SwiftSyntax
import SwiftSyntaxBuilder

extension DeclSyntax {
    init(source: String) {
        self.init(stringLiteral: source)
    }
}
