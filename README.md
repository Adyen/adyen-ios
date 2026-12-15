![GitHub Workflow Status](https://img.shields.io/github/actions/workflow/status/adyen/adyen-ios/verify-os-compatibility.yml?branch=develop)
[![SwiftPM](https://img.shields.io/badge/swift%20package%20manager-compatible-brightgreen.svg)](https://swiftpackageregistry.com/Adyen/adyen-ios)
[![Coverage](https://sonarcloud.io/api/project_badges/measure?project=Adyen_adyen-ios&metric=coverage)](https://sonarcloud.io/component_measures?metric=coverage&id=Adyen_adyen-ios)

[![Sonarcloud Status](https://sonarcloud.io/api/project_badges/measure?project=Adyen_adyen-ios&metric=alert_status)](https://sonarcloud.io/dashboard?id=Adyen_adyen-ios)
[![SonarCloud Bugs](https://sonarcloud.io/api/project_badges/measure?project=Adyen_adyen-ios&metric=bugs)](https://sonarcloud.io/component_measures/metric/reliability_rating/list?id=Adyen_adyen-ios)
[![SonarCloud Vulnerabilities](https://sonarcloud.io/api/project_badges/measure?project=Adyen_adyen-ios&metric=vulnerabilities)](https://sonarcloud.io/component_measures/metric/security_rating/list?id=Adyen_adyen-ios)
[![Maintainability Rating](https://sonarcloud.io/api/project_badges/measure?project=Adyen_adyen-ios&metric=sqale_rating)](https://sonarcloud.io/dashboard?id=Adyen_adyen-ios)
[![Reliability Rating](https://sonarcloud.io/api/project_badges/measure?project=Adyen_adyen-ios&metric=reliability_rating)](https://sonarcloud.io/dashboard?id=Adyen_adyen-ios)
[![Security Rating](https://sonarcloud.io/api/project_badges/measure?project=Adyen_adyen-ios&metric=security_rating)](https://sonarcloud.io/dashboard?id=Adyen_adyen-ios)

[![Swift Versions](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2FAdyen%2Fadyen-ios%2Fbadge%3Ftype%3Dswift-versions)](https://swiftpackageindex.com/Adyen/adyen-ios)
[![Supported Platforms](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2FAdyen%2Fadyen-ios%2Fbadge%3Ftype%3Dplatforms)](https://swiftpackageindex.com/Adyen/adyen-ios)
<br/>

![iOS Logo](https://user-images.githubusercontent.com/2648655/198585678-047a1f5c-1463-4837-90b7-01e8094c9830.png)


# Adyen iOS

> ### :rotating_light: Are you integrating with v5?
>
> This branch documents **v6**, which is currently in **alpha** and under active development. Its public API can still change, and the v5 API is not available here.
>
> For the latest stable release, use the [**`v5` branch**][branch.v5] and the [v5 integration guides](https://docs.adyen.com/online-payments/build-your-integration/?platform=iOS).

Adyen iOS provides you with the building blocks to create a checkout experience for your shoppers, allowing them to pay using the payment method of their choice.

In v6 you can integrate with Drop-in, the all-in-one payment UI, or with Components, one per payment method.

## SDK lifecycle

| Major version | State                  | Deprecated    | End-of-life   |
|---------------|------------------------|---------------|---------------|
| 6.x.x         | Alpha (in development) | ---           | ---           |
| 5.x.x         | Active                 | ---           | ---           |
| 4.x.x         | Inactive               | December 2026 | December 2027 |
| 3.x.x         | End-of-life            | November 2021 | November 2022 |

More information about our versioning and the Drop-in/Components lifecycle can be found [here](https://docs.adyen.com/online-payments/upgrade-your-integration/).

## v6 alpha documentation

The v6 API documented in this branch is currently alpha. These guides describe the current public v6 API.

* [v6 foundations][docs.github.v6.readme]
* [Drop-in][docs.github.v6.dropIn]
* [Card component overview][docs.github.v6.card]
* [Card component: session flow][docs.github.v6.cardSession]
* [Apple Pay][docs.github.v6.applePay]
* [Other payment methods][docs.github.v6.paymentMethods]
* [Results and errors][docs.github.v6.results]
* [Checkout theme][docs.github.v6.theme]
* [Localization][docs.github.v6.localization]
* [Client-side encryption][docs.github.v6.encryption]
* [Migration notes][docs.github.v6.migration]

## Installation

Adyen iOS is available through [Swift Package Manager](https://swift.org/package-manager/).

### Minimum Requirements

- iOS 16.0
- Xcode 15.0
- Swift 5.9

### Swift Package Manager

1. Follow Apple's [Adding Package Dependencies to Your App](https://developer.apple.com/documentation/xcode/adding_package_dependencies_to_your_app) guide on how to add a Swift Package dependency.
2. Use `https://github.com/Adyen/adyen-ios` as the repository URL.
3. Specify the version to be at least `6.0.0-alpha.1`.

You can add all modules or select individual modules to add to your integration.

* `AdyenCheckout`: the v6 entry point. It includes `Adyen`, `AdyenUI`, `AdyenCard`, `AdyenComponents`, `AdyenActions`, `AdyenDropIn`, `AdyenSession`, `AdyenEncryption` and `AdyenTwint`.
* `Adyen`: core module.
* `AdyenUI`: shared UI and theming.
* `AdyenCard`: the card component. It includes `AdyenCardScanner`.
* `AdyenComponents`: all other payment components.
* `AdyenActions`: action handling, such as 3D Secure, redirects, vouchers and QR codes.
* `AdyenDropIn`: Drop-in.
* `AdyenEncryption`: client-side encryption of card and bank account details.
* `AdyenSession`: handler for the session flow.
* `AdyenCardScanner`: card scanning with the camera.
* `AdyenTwint`: Twint native flow.
* `AdyenWeChatPay`: WeChat Pay. Add it explicitly to support WeChat Pay.
* `AdyenCashAppPay`: Cash App Pay component.
* `AdyenDelegatedAuthentication`: delegated authentication support for 3D Secure 2.
* `AdyenSwiftUI`: helpers for SwiftUI apps. Add it explicitly to use them.

:warning: _`AdyenWeChatPay` and `AdyenWeChatPayInternal` modules don't support any simulators and can only be tested on a real device._

### Imports

`AdyenCheckout` does not re-export the modules it includes, so import every module whose types you use:

| Module | Types you use from it |
| --- | --- |
| `AdyenCheckout` | `Checkout`, `CheckoutConfiguration`, `CheckoutCallbacks`, `ActionOnlyCheckoutCallbacks`, `CheckoutPaymentComponent`, `CheckoutDropInComponent` |
| `Adyen` | `Environment`, `SessionResponse`, `PaymentMethodType`, `CheckoutResult`, `CheckoutError`, `Action`, `AddressCallbacks`, `CheckoutLocalizationProvider` |
| `AdyenCard` | `CardConfiguration`, `CardCallbacks`, `BillingAddressMode` |
| `AdyenComponents` | `ApplePayConfiguration`, `ApplePayCallbacks`, `ACHDirectDebitConfiguration` |
| `AdyenActions` | `AuthenticationConfiguration`, `TwintActionConfiguration` |
| `AdyenDropIn` | `DropInConfiguration` |
| `AdyenUI` | `CheckoutTheme`, `CheckoutColors` |
| `AdyenEncryption` | `CheckoutEncryptor`, `CheckoutCard` |

### CocoaPods

:warning: _CocoaPods is no longer supported. `5.27.0` is the last v5 version and `6.0.0-alpha.1` the last v6 version available on CocoaPods. Use [Swift Package Manager](#swift-package-manager) to get newer versions. See the [migration notes](MIGRATION.md#600-alpha2) for how to switch._

## Getting started

The v6 API is centered around `Checkout.setup(...)` as the entry point, `CheckoutConfiguration` as the shared configuration container, callbacks supplied as a value before setup, and Drop-in or payment components created from the resulting checkout. See the [v6 foundations guide][docs.github.v6.readme] for the full reference.

### Session flow

Use the session flow when your backend starts checkout with [`/sessions`][apiExplorer.sessions]. Adyen manages the flow, including payment submission and action handling.

```swift
import Adyen
import AdyenActions
import AdyenCard
import AdyenCheckout

let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey
) {
    CardConfiguration()
    AuthenticationConfiguration()
        .requestorAppURL(URL(string: "https://your-domain.example/adyen")!)
}

let callbacks = CheckoutCallbacks(
    onComplete: { result in
        // Handle the payment result here.
    },
    onFailure: { error in
        // Handle the error here.
    }
)

let checkout = try await Checkout.setup(
    with: sessionResponse,
    configuration: configuration,
    callbacks: callbacks
)

guard let card = checkout.paymentMethods.regular.first(where: { $0.type == .scheme }) else { return }
let component = try checkout.createPaymentComponent(for: card)
```

In session flow the effective `amount` comes from the `/sessions` response, and settings such as `storePaymentMethodMode` and installments are session-controlled. See the [session flow guide][docs.github.v6.cardSession].

### Action-only flow

If your app only needs to handle actions, set up checkout without a `SessionResponse` and call `checkout.handle(action:)` when your backend returns an action.

```swift
let callbacks = ActionOnlyCheckoutCallbacks(
    onAdditionalDetails: { data in
        // Send `data` to your server, which makes a /payments/details request.
        // Return the `resultCode` from the response.
        return .completion(resultCode: resultCode)
    },
    onFailure: { error in
        // Handle the error here.
    }
)
.onAction { [weak self] actionData, actionViewController in
    self?.present(actionViewController, animated: true)
}
.onComplete { result in
    // Handle the payment result here.
}

let checkout = try await Checkout.setup(
    configuration: configuration,
    callbacks: callbacks
)
```

`onAdditionalDetails` can't throw, so handle errors from your server call inside it. Return `.completion(resultCode:)` with the `resultCode` of the `/payments/details` response. See [results and errors][docs.github.v6.results].

### Drop-in

Drop-in shows the available payment methods in a list and handles the whole payment, including actions. Create it from the checkout and present its view controller:

```swift
let dropIn = try checkout.createDropIn()

present(dropIn.viewController, animated: true)
```

To change its behavior, add `DropInConfiguration` to the `CheckoutConfiguration`. See the [Drop-in guide][docs.github.v6.dropIn].

### Presenting a payment component

`createPaymentComponent(for:)` returns a `CheckoutPaymentComponent`. Use its `viewController` for presentation.

```swift
present(UINavigationController(rootViewController: component.viewController), animated: true)
```

### Presenting actions

Set `.onAction` on the callbacks value before passing it to `Checkout.setup`.

When an action has a view controller for you to present, checkout builds it and hands it to `onAction(_:)` together with an `ActionData` describing the action.

```swift
.onAction { [weak self] actionData, actionViewController in
    // Use `actionData.type` to check which action is shown.
    self?.present(actionViewController, animated: true)
}
```

`ActionData.type` is an `ActionType`, a `RawRepresentable` struct with the known values `redirect`, `nativeRedirect`, `threeDS2`, `sdk`, `qrCode`, `await` and `voucher`. It is a struct rather than an enum so that new action types do not break exhaustive `switch` statements in your code. Always handle unknown values. When you do not set `onAction(_:)`, checkout presents the action on the payment component that started the flow; the action-only flow has no such component, so it always needs a handler.

`onAction(_:)` is not invoked for every action, only when an action has a view controller for you to present. For example, the SDK presents the 3DS2 challenge itself, so the challenge does not invoke `onAction(_:)`.

Drop-in presents actions within its own navigation stack, so `onAction(_:)` is not invoked for actions raised inside a Drop-in flow.

### Handling redirects

Pass incoming URLs to the SDK so active redirect actions can resume after the shopper returns from a browser or an external app. It is safe to pass all incoming URLs; any URL not belonging to an active checkout redirect is ignored.

```swift
func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
    Checkout.handleReturn(url: url)
    return true
}
```

For `SceneDelegate` and SwiftUI entry points, see the [v6 foundations guide][docs.github.v6.readme].

## Components

In v6 you pick a payment method from `checkout.paymentMethods` (`.regular` or `.stored`) and pass it to `createPaymentComponent(for:)`.

```swift
// A regular payment method from the current checkout flow (for example, a debit card).
let cards = checkout.paymentMethods.regular
    .compactMap { $0 as? CardPaymentMethod }
    .filter { $0.type == .scheme }
guard let card = cards.first(where: { $0.fundingSource == .debit }) ?? cards.first else { return }

let component = try checkout.createPaymentComponent(for: card)

// A stored payment method.
guard let storedCard = checkout.paymentMethods.stored
    .compactMap({ $0 as? StoredCardPaymentMethod })
    .first else { return }

let storedComponent = try checkout.createPaymentComponent(for: storedCard)
```

### Available Components

The v6 alpha currently supports:

* Card, including stored cards
* Apple Pay
* ACH Direct Debit
* BACS Direct Debit
* BLIK
* Issuer list payment methods, such as online banking
* Twint
* Instant payment methods, which redirect the shopper without a form
* Stored payment methods

The remaining payment methods are still being migrated to the v6 API. See the [card component guide][docs.github.v6.card] and the [payment methods guide][docs.github.v6.paymentMethods].

## Customization

Checkout-wide styling is configured with `CheckoutTheme` on `CheckoutConfiguration`, and applies to every payment component and action created from that checkout flow. Start from `CheckoutColors.default` and override only the tokens you need.

```swift
let theme = CheckoutTheme(
    colors: CheckoutColors(
        background: .systemBackground,
        container: .secondarySystemBackground,
        primary: .black,
        textOnPrimary: .white,
        highlight: .systemBlue,
        destructive: .systemRed,
        text: .label,
        textSecondary: .secondaryLabel
    )
)

let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey
) {
    CardConfiguration()
}
.theme(theme)
```

A full list of color tokens can be found in the [checkout theme guide][docs.github.v6.theme].

Strings can be overridden at runtime with `localizationProvider(_:)` on `CheckoutConfiguration`, or by adding `.strings` and `.xcstrings` files to your app bundle to add a fully new language. See the [localization guide][docs.github.v6.localization].

## See also

* [Complete Documentation](https://docs.adyen.com/online-payments/build-your-integration/?platform=iOS)

* [API Reference][reference]

* [v6 foundations][docs.github.v6.readme]

* [v5 to v6 migration notes][docs.github.v6.migration]

## Demo App

We provide a fully working **Demo App** to explore the checkout integration in a sandbox environment.

The Demo App includes:

* Sample integrations for the session flow
* UIKit and SwiftUI examples
* Drop-in
* Common payment methods (Card, Apple Pay, BLIK, Instant Payments, Issuer List)

> **Note:** We recommend using your own backend server. Direct API usage with `ADYEN_SERVER_API_KEY` is possible for testing only and **not** for production.

For detailed setup, see the [Demo README](Demo/README.md).

## Support

If you have a feature request, or spotted a bug or a technical problem, create a GitHub issue. For other questions, contact our Support Team via [Customer Area](https://ca-live.adyen.com/ca/ca/contactUs/support.shtml) or via email: [support@adyen.com](mailto:support@adyen.com)

## Contributing

We strongly encourage you to join us in contributing to this repository so everyone can benefit from:
* New features and functionality
* Resolved bug fixes and issues
* Any general improvements


Read our [**contribution guidelines**](CONTRIBUTING.md) to find out how.

## License

This repository is open source and available under the MIT license. For more information, see the LICENSE file.

[reference]: https://adyen.github.io/adyen-ios/6.0.0-alpha.1/documentation/adyen/

[apiExplorer.sessions]: https://docs.adyen.com/api-explorer/#/CheckoutService/latest/post/sessions

[branch.v5]: https://github.com/Adyen/adyen-ios/tree/v5
[docs.github.v6.readme]: guides/v6/README.md
[docs.github.v6.dropIn]: guides/v6/drop-in.md
[docs.github.v6.card]: guides/v6/card.md
[docs.github.v6.cardSession]: guides/v6/card-session-flow.md
[docs.github.v6.applePay]: guides/v6/apple-pay.md
[docs.github.v6.paymentMethods]: guides/v6/payment-methods.md
[docs.github.v6.results]: guides/v6/results-and-errors.md
[docs.github.v6.theme]: guides/v6/theme.md
[docs.github.v6.localization]: guides/v6/localization.md
[docs.github.v6.encryption]: guides/v6/encryption.md
[docs.github.v6.migration]: MIGRATION.md
