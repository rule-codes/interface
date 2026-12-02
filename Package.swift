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
        .library(name: "Interface Dependencies", targets: ["Interface Dependencies"]),
        .library(name: "Interface Syntax", targets: ["Interface Syntax"]),
        .library(name: "Interface Macro", targets: ["Interface Macro"]),
    ],
    traits: [
        .trait(name: "Dependencies", description: "Dependencies integration")
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/environment", branch: "main", traits: [.defaults, "Test"]),
        .package(url: "https://github.com/rule-codes/functor", branch: "main"),
        .package(url: "https://github.com/rule-codes/finite", branch: "main"),
        .package(url: "https://github.com/rule-codes/algebra", branch: "main"),
        .package(url: "https://github.com/rule-codes/dependencies", branch: "main"),
        .package(url: "https://github.com/rule-codes/optic", branch: "main", traits: ["Coproduct"]),
        .package(url: "https://github.com/rule-codes/operation", branch: "main"),
        .package(url: "https://github.com/rule-codes/coproduct", branch: "main"),
        .package(url: "https://github.com/rule-codes/product", branch: "main"),
        .package(url: "https://github.com/swiftlang/swift-syntax.git", "604.0.0"..<"605.0.0"),
    ],
    targets: [
        .target(
            name: "Interface Dependencies",
            dependencies: [
                .target(name: "Interface Macro"),
                .product(name: "Dependencies", package: "dependencies"),
                .product(name: "Issue Reporting", package: "environment"),
            ]
        ),
        .target(
            name: "Interface Syntax",
            dependencies: [
                .product(name: "Type Algebra Syntax", package: "algebra"),
                .product(name: "Operation Syntax", package: "operation"),
                .product(name: "Product Syntax", package: "product"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
            ]
        ),
        .target(
            name: "Interface Macro Core",
            dependencies: [
                .product(name: "Operation Macro Core", package: "operation"),
                .product(name: "Type Algebra Syntax", package: "algebra"),
                .target(name: "Interface Syntax"),
                .product(name: "Operation Syntax", package: "operation"),
                .product(name: "Product Syntax", package: "product"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
            ]
        ),
        .macro(
            name: "Interface Macro Plugin",
            dependencies: [
                .product(name: "Operation Macro Core", package: "operation"),
                .target(name: "Interface Macro Core"),
                .product(name: "Type Algebra Syntax", package: "algebra"),
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
            ]
        ),
        .target(
            name: "Interface Macro",
            dependencies: [
                .product(name: "Finite Macro", package: "finite"),
                .product(name: "Representable Macro", package: "functor"),
                .target(name: "Interface Macro Plugin"),
                .product(name: "Case Macro", package: "optic"),
                .product(name: "Eliminator Macro", package: "coproduct"),
                .product(name: "Fold Macro", package: "optic"),
                .product(name: "Operation Macro", package: "operation"),
                .product(name: "Optic", package: "optic"),
                .product(name: "Prism Macro", package: "optic"),
                .product(name: "Product Macro", package: "product"),
            ]
        ),
        .testTarget(
            name: "Interface Macro Tests",
            dependencies: [
                .target(name: "Interface Macro"),
                .target(name: "Interface Macro Core"),
                .target(name: "Interface Dependencies"),
                .product(name: "Issue Reporting", package: "environment"),
                .product(name: "SwiftParser", package: "swift-syntax"),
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
