import Algebra_Shape_Macro_Support
import Product_Syntax
import SwiftSyntax

extension Interface.Derivation {
    struct Model {
        let declaration: DeclSyntax
        let analysis: Algebra.Shape.Syntax.Requirements
    }
}
