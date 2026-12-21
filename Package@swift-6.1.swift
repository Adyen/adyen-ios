// swift-tools-version:6.1
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "Adyen",
    defaultLocalization: "en-us",
    platforms: [.iOS(.v16)],
    products: [
        .library(
            name: "AdyenCheckout",
            targets: ["AdyenCheckout"]
        ),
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
    traits: [
        .trait(name: "Card", description: "Card payments (AdyenCard, card scanner)."),
        .trait(name: "Twint", description: "Twint payments (AdyenTwint, TwintSDK)."),
        .trait(name: "Actions", description: "Payment actions (redirect, 3DS2, vouchers, ...) and Drop-in."),
        .default(enabledTraits: ["Card", "Twint", "Actions"])
    ],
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
    targets: [
        .target(
            name: "Adyen",
            dependencies: [
                .product(name: "AdyenNetworking", package: "adyen-networking-ios")
            ],
            path: "Adyen",
            exclude: [
                "Info.plist"
            ],
            resources: [.process("PrivacyInfo.xcprivacy")]
        ),
        .target(
            name: "AdyenEncryption",
            path: "AdyenEncryption",
            exclude: ["Info.plist"]
        ),
        .target(
            name: "AdyenSwiftUI",
            dependencies: [.target(name: "AdyenCheckout")],
            path: "AdyenSwiftUI",
            exclude: ["Info.plist"]
        ),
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
        .target(
            name: "AdyenCardScanner",
            path: "AdyenCardScanner",
            exclude: [
                "Info.plist"
            ]
        ),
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
        .target(
            name: "AdyenSession",
            dependencies: [
                .target(name: "Adyen")
            ],
            path: "AdyenSession",
            exclude: ["Info.plist"]
        ),
        .target(
            name: "AdyenDropIn",
            dependencies: [
                .target(name: "Adyen"),
                .target(name: "AdyenCard", condition: .when(traits: ["Card"])),
                .target(name: "AdyenComponents"),
                .target(name: "AdyenActions"),
                .target(name: "AdyenUI")
            ],
            path: "AdyenDropIn",
            exclude: ["Info.plist"]
        ),
        .target(
            name: "AdyenWeChatPay",
            dependencies: [
                .product(name: "AdyenWeChatPayInternal", package: "adyen-wechatpay-ios"),
                .target(name: "AdyenActions"),
                .target(name: "AdyenCheckout")
            ],
            path: "AdyenWeChatPay/WeChatPayActionComponent"
        ),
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
        .target(
            name: "AdyenCheckout",
            dependencies: [
                .target(name: "Adyen"),
                .target(name: "AdyenDropIn", condition: .when(traits: ["Actions"])),
                .target(name: "AdyenSession"),
                .target(name: "AdyenCard", condition: .when(traits: ["Card"])),
                .target(name: "AdyenComponents"),
                .target(name: "AdyenActions", condition: .when(traits: ["Actions"])),
                .target(name: "AdyenTwint", condition: .when(traits: ["Twint"]))
            ],
            path: "AdyenCheckout",
            exclude: ["Info.plist"]
        ),
        .target(
            name: "AdyenUI",
            dependencies: [
                .target(name: "Adyen")
            ],
            path: "AdyenUI",
            exclude: ["Info.plist"]
        ),
        .binaryTarget(
            name: "TwintSDK",
            path: "XCFramework/Dynamic/TwintSDK.xcframework"
        ),
        .target(
            name: "AdyenDelegatedAuthentication",
            dependencies: [
                .product(name: "AdyenAuthentication", package: "adyen-authentication-ios"),
                .target(name: "AdyenCheckout")
            ],
            path: "AdyenDelegatedAuthentication",
            exclude: ["Info.plist"]
        )
    ],
    swiftLanguageModes: [.v5]
)
