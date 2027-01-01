// swift-tools-version: 6.4

import CompilerPluginSupport
import PackageDescription

let package = Package(
    name: "interface",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Interface", targets: ["Interface"]),
        .library(name: "Interface Test Support", targets: ["Interface Test Support"]),
        .library(name: "Interface Answers", targets: ["Interface Answers"]),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/compiler", branch: "main"),
        .package(url: "https://github.com/rule-codes/functor", branch: "main", traits: ["Finite"]),
        .package(url: "https://github.com/rule-codes/finite", branch: "main", traits: [.defaults, "Syntax"]),
        .package(url: "https://github.com/rule-codes/algebra", branch: "main", traits: [.defaults, "Syntax"]),
        .package(url: "https://github.com/rule-codes/either", branch: "main"),
        .package(url: "https://github.com/rule-codes/ownership", branch: "main"),
        .package(url: "https://github.com/rule-codes/source", branch: "main"),
        .package(url: "https://github.com/rule-codes/optic", branch: "main", traits: ["Macro"]),
        .package(url: "https://github.com/rule-codes/operation", branch: "main", traits: [.defaults, "Syntax"]),
        .package(url: "https://github.com/rule-codes/coproduct", branch: "main", traits: [.defaults, "Syntax"]),
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro", "Syntax"]),
        .package(url: "https://github.com/swiftlang/swift-syntax.git", "604.0.0"..<"605.0.0"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [
        .macro(
            name: "Interface Macro Plugin",
            dependencies: [
                .product(name: "Operation Syntax", package: "operation"),
                .product(name: "Product Syntax", package: "product"),
                .product(name: "Algebra Shape Syntax", package: "algebra"),
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
            ]
        ),
        .target(
            name: "Interface",
            dependencies: [
                .target(name: "Interface Macro Plugin"),
                .product(name: "Either", package: "either"),
                .product(name: "Source", package: "source"),
                .product(name: "Finite Macro", package: "finite"),
                .product(name: "Functor Representable Macro", package: "functor"),
                .product(name: "Optic Case Macro", package: "optic"),
                .product(name: "Coproduct Eliminator", package: "coproduct"),
                .product(name: "Optic Fold Macro", package: "optic"),
                .product(name: "Operation", package: "operation"),
                .product(name: "Operation Macro", package: "operation"),
                .product(name: "Optic", package: "optic"),
                .product(name: "Optic Prism Macro", package: "optic"),
                .product(name: "Ownership", package: "ownership"),
                .product(name: "Product Macro", package: "product"),
            ]
        ),
        .target(
            name: "Interface Test Support",
            dependencies: [
                .target(name: "Interface")
            ]
        ),
        .target(
            name: "Interface Answers",
            dependencies: [
                .target(name: "Interface")
            ]
        ),
        .testTarget(
            name: "Interface Tests",
            dependencies: [
                .target(name: "Interface"),
                .target(name: "Interface Test Support"),
                .target(name: "Interface Answers"),
                .product(name: "Either", package: "either"),
                .target(name: "Interface Macro Plugin"),
                .product(name: "Operation", package: "operation"),
                .product(name: "Operation Syntax", package: "operation"),
                .product(name: "Product Syntax", package: "product"),
                .product(name: "Algebra Shape Syntax", package: "algebra"),
                .product(name: "Finite Macro", package: "finite"),
                .product(name: "Source", package: "source"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftParser", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacroExpansion", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
                .product(name: "Compiler Test Support", package: "compiler"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ],
            resources: [.copy("Fixtures")]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
