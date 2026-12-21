// swift-tools-version:5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

// How this file works
//
// `Package.swift` is the manifest of a Swift package. It is plain Swift code that SwiftPM (and Xcode)
// runs to learn what the package contains. The only thing it must do is create a `Package` value
// named `package`.
//
// The first line (`swift-tools-version`) is required and selects which `PackageDescription` API you can use.
// Newer tools versions unlock more API, for example:
//   - 5.9: `package` access modifier, macros (`.macro` targets).
//   - 6.0: `swiftLanguageModes` (Swift 6 language mode is the default from here on).
//   - 6.1: package traits (`traits:` and `.when(traits:)`).
//
// Version-specific manifests: SwiftPM picks the file with the highest matching suffix for the
// toolchain in use. This repo has two:
//   - `Package.swift` (this file, tools 5.9): used by older toolchains. Everything is always included.
//   - `Package@swift-6.1.swift`: used by Swift 6.1+ (Xcode 16.3+). Same layout, plus the `Card`, `Twint`
//     and `Actions` traits so integrators can opt out of features.
// Keep both files in sync when you change one.
//
// The building blocks, from the outside in:
//   1. products      -> what integrators can pick in Xcode's "Choose Package Products" dialog.
//   2. dependencies  -> other packages this package needs.
//   3. targets       -> the modules (folders of source code) that get compiled.
// A product points at targets; targets depend on other targets or on products from dependencies.

import PackageDescription

let package = Package(
    // The package name. Integrators refer to it as `package: "Adyen"` in `.product(name:package:)`
    // when the identity can't be inferred from the URL.
    name: "Adyen",

    // The language used when a resource has no localization for the user's language.
    // Required as soon as any target ships localized resources (`.strings` files).
    defaultLocalization: "en-us",

    // Minimum OS versions. Integrators with a lower deployment target can't add the package.
    // Other options: `.macOS(.v13)`, `.watchOS(...)`, `.tvOS(...)`, `.visionOS(...)`.
    platforms: [.iOS(.v16)],

    // Products
    //
    // Products are the public "menu" of the package. Only products are visible to integrators;
    // targets that no product lists are internal building blocks.
    //
    // - `.library(name:targets:)` creates a library. Its `type` can be:
    //     - omitted (automatic): Xcode/SwiftPM decide static or dynamic linking. Recommended.
    //     - `.static` or `.dynamic`: force a linking style.
    // - `.executable(name:targets:)` creates a command-line tool.
    // - `.plugin(name:targets:)` exposes a build tool or command plugin.
    //
    // A product includes its targets and everything those targets depend on. That's why adding
    // `AdyenCheckout` is enough: its target pulls in Adyen, AdyenCard, AdyenDropIn, ...
    // SwiftPM can only add products, never subtract them. To let integrators remove features,
    // see the traits in `Package@swift-6.1.swift`.
    products: [
        // Main product. Includes Session, Drop-in, Card, Components, Actions (3DS2), Twint and UI.
        .library(
            name: "AdyenCheckout",
            targets: ["AdyenCheckout"]
        ),
        // Optional add-ons. Their targets depend on `AdyenCheckout`, so picking one also brings AdyenCheckout in.
        .library(
            name: "AdyenWeChatPay",
            targets: ["AdyenWeChatPay"]
        ),
        .library(
            name: "AdyenCashAppPay",
            targets: ["AdyenCashAppPay"]
        ),
        .library(
            name: "AdyenDelegatedAuthentication",
            targets: ["AdyenDelegatedAuthentication"]
        ),
        .library(
            name: "AdyenSwiftUI",
            targets: ["AdyenSwiftUI"]
        )
    ],

    // Dependencies
    //
    // Other packages this package needs. Version requirement options:
    //   - `exact: "2.4.4"`               -> only that version (used here, so integrators get tested versions).
    //   - `from: "2.4.4"`                -> 2.4.4 up to, but not including, 3.0.0 (most common).
    //   - `"2.4.0"..<"2.6.0"`            -> a custom range.
    //   - `branch: "main"` / `revision:` -> a branch or commit (not allowed in released packages).
    //   - `.package(path: "../Local")`   -> a local folder, handy during development.
    // Declaring a dependency here only downloads it; a target must still list one of its products.
    dependencies: [
        .package(
            url: "https://github.com/Adyen/adyen-3ds2-ios",
            exact: "2.4.4"
        ),
        .package(
            url: "https://github.com/Adyen/adyen-authentication-ios",
            exact: "3.2.0"
        ),
        .package(
            url: "https://github.com/Adyen/adyen-networking-ios",
            exact: "3.1.0"
        ),
        .package(
            url: "https://github.com/Adyen/adyen-wechatpay-ios",
            exact: "2.2.0"
        ),
        .package(
            url: "https://github.com/cashapp/cash-app-pay-ios-sdk",
            exact: "0.6.2"
        )
    ],

    // Targets
    //
    // A target is one module: a folder of sources compiled together and imported with `import <name>`.
    // Target kinds:
    //   - `.target`        -> a regular library module (all targets here).
    //   - `.binaryTarget`  -> a prebuilt `.xcframework`, from a local `path:` or a remote `url:` + `checksum:`.
    //   - `.testTarget`    -> unit tests (this repo runs tests through Adyen.xcodeproj instead).
    //   - `.executableTarget`, `.macro`, `.plugin`, `.systemLibrary` -> tools, macros, plugins, C libraries.
    //
    // Common `.target` parameters:
    //   - `dependencies:` -> `.target(name:)` for a target in this package,
    //                        `.product(name:package:)` for a product of an external package.
    //                        Add `condition: .when(platforms: [.iOS])` (or `.when(traits:)` in 6.1+)
    //                        to depend on something only in some cases.
    //   - `path:`         -> the source folder. Default is `Sources/<target name>`.
    //   - `exclude:`      -> files in `path` that are neither sources nor resources (for example `Info.plist`).
    //   - `resources:`    -> files bundled with the module: `.process(...)` optimizes them (images, strings),
    //                        `.copy(...)` copies them as is. Access them with `Bundle.module`.
    //   - `swiftSettings:` / `linkerSettings:` -> compiler flags (`.define("FLAG")`), linked frameworks, etc.
    //
    // A target can only `import` the targets and products it lists in `dependencies`.
    // Order of targets in this array doesn't matter; cycles are not allowed.
    targets: [
        // Core module: payment method models, networking, analytics. Every other module builds on it.
        .target(
            name: "Adyen",
            dependencies: [
                .product(name: "AdyenNetworking", package: "adyen-networking-ios")
            ],
            path: "Adyen",
            exclude: [
                "Info.plist"
            ],
            // The privacy manifest Apple requires for SDKs, bundled into the module.
            resources: [.process("PrivacyInfo.xcprivacy")]
        ),
        // Client-side encryption of card data. Has no dependencies.
        .target(
            name: "AdyenEncryption",
            path: "AdyenEncryption",
            exclude: ["Info.plist"]
        ),
        // Add-on: SwiftUI helpers.
        .target(
            name: "AdyenSwiftUI",
            dependencies: [.target(name: "AdyenCheckout")],
            path: "AdyenSwiftUI",
            exclude: ["Info.plist"]
        ),
        // Action handling: redirects, 3DS2 challenges, vouchers, QR codes, await screens.
        .target(
            name: "AdyenActions",
            dependencies: [
                .target(name: "Adyen"),
                .target(name: "AdyenUI"),
                .product(name: "Adyen3DS2", package: "adyen-3ds2-ios")
            ],
            path: "AdyenActions",
            exclude: [
                "Info.plist"
            ]
        ),
        // Card component: card form, validation, encryption, card scanning.
        .target(
            name: "AdyenCard",
            dependencies: [
                .target(name: "Adyen"),
                .target(name: "AdyenEncryption"),
                .target(name: "AdyenUI"),
                .target(name: "AdyenComponents"),
                .target(name: "AdyenCardScanner")
            ],
            path: "AdyenCard",
            exclude: [
                "Info.plist"
            ]
        ),
        // Card scanning with the camera. Used by AdyenCard.
        .target(
            name: "AdyenCardScanner",
            path: "AdyenCardScanner",
            exclude: [
                "Info.plist"
            ]
        ),
        // Other payment method components: BLIK, ACH, BACS, Apple Pay, issuer lists, generic ones.
        .target(
            name: "AdyenComponents",
            dependencies: [
                .target(name: "Adyen"),
                .target(name: "AdyenUI"),
                .target(name: "AdyenEncryption")
            ],
            path: "AdyenComponents",
            exclude: ["Info.plist"]
        ),
        // Sessions flow: wraps the `/sessions` endpoint.
        .target(
            name: "AdyenSession",
            dependencies: [
                .target(name: "Adyen")
            ],
            path: "AdyenSession",
            exclude: ["Info.plist"]
        ),
        // Drop-in: the all-in-one payment method list and flow.
        .target(
            name: "AdyenDropIn",
            dependencies: [
                .target(name: "Adyen"),
                .target(name: "AdyenCard"),
                .target(name: "AdyenComponents"),
                .target(name: "AdyenActions"),
                .target(name: "AdyenUI")
            ],
            path: "AdyenDropIn",
            exclude: ["Info.plist"]
        ),
        // Add-on: WeChat Pay. Needs AdyenActions because WeChat Pay is handled as an action.
        .target(
            name: "AdyenWeChatPay",
            dependencies: [
                .product(name: "AdyenWeChatPayInternal", package: "adyen-wechatpay-ios"),
                .target(name: "AdyenActions"),
                .target(name: "AdyenCheckout")
            ],
            // `path` can point at a subfolder; only that folder is compiled.
            path: "AdyenWeChatPay/WeChatPayActionComponent"
        ),
        // Add-on: Cash App Pay, using Cash App's PayKit SDK.
        .target(
            name: "AdyenCashAppPay",
            dependencies: [
                .target(name: "Adyen"),
                .target(name: "AdyenUI"),
                .product(name: "PayKit", package: "cash-app-pay-ios-sdk"),
                .product(name: "PayKitUI", package: "cash-app-pay-ios-sdk"),
                .target(name: "AdyenCheckout")
            ],
            path: "AdyenCashAppPay",
            exclude: ["Info.plist"]
        ),
        // Twint component. Wraps the prebuilt TwintSDK binary declared below.
        .target(
            name: "AdyenTwint",
            dependencies: [
                .target(name: "Adyen"),
                .target(name: "AdyenUI"),
                .target(name: "TwintSDK")
            ],
            path: "AdyenTwint",
            exclude: ["Info.plist"]
        ),
        // The umbrella module behind the `AdyenCheckout` product. Its dependencies decide what the
        // product contains. In `Package@swift-6.1.swift`, Card, Twint, Actions and Drop-in are
        // conditional on traits here.
        .target(
            name: "AdyenCheckout",
            dependencies: [
                .target(name: "Adyen"),
                .target(name: "AdyenDropIn"),
                .target(name: "AdyenSession"),
                .target(name: "AdyenCard"),
                .target(name: "AdyenComponents"),
                .target(name: "AdyenActions"),
                .target(name: "AdyenTwint")
            ],
            path: "AdyenCheckout",
            exclude: ["Info.plist"]
        ),
        // Shared UI: forms, lists, theming.
        .target(
            name: "AdyenUI",
            dependencies: [
                .target(name: "Adyen")
            ],
            path: "AdyenUI",
            exclude: ["Info.plist"]
        ),
        // A prebuilt framework shipped inside the repo. Remote binaries use
        // `.binaryTarget(name:url:checksum:)` instead.
        .binaryTarget(
            name: "TwintSDK",
            path: "XCFramework/Dynamic/TwintSDK.xcframework"
        ),
        // Add-on: delegated authentication (authenticate payments with device biometrics).
        .target(
            name: "AdyenDelegatedAuthentication",
            dependencies: [
                .product(name: "AdyenAuthentication", package: "adyen-authentication-ios"),
                .target(name: "AdyenCheckout")
            ],
            path: "AdyenDelegatedAuthentication",
            exclude: ["Info.plist"]
        )
    ]
)
