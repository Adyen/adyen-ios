# Adyen iOS v6

This guide covers the v6 checkout entry points and the shared concepts used by all payment method docs.

For the payment UIs, see [drop-in.md](drop-in.md), [card.md](card.md), [card-session-flow.md](card-session-flow.md), [apple-pay.md](apple-pay.md) and [payment-methods.md](payment-methods.md). For outcomes and errors, see [results-and-errors.md](results-and-errors.md). For customization, see [theme.md](theme.md) and [localization.md](localization.md). For migration notes, see [../../MIGRATION.md](../../MIGRATION.md).

## Overview

The public integration surface is centered around four concepts:

- `Checkout.setup(...)` is the entry point for checkout flows.
- `CheckoutConfiguration` is the shared configuration container.
- Flow callbacks are supplied in a `CheckoutCallbacks` or `ActionOnlyCheckoutCallbacks` value.
- Drop-in and payment components are created from `Checkout`.

## Installation

Import the modules used by these examples:

```swift
import Adyen
import AdyenActions
import AdyenCard
import AdyenCheckout
import AdyenUI
import UIKit
```

`AdyenCheckout` provides the setup APIs for session and action-only flows. The advanced flow is not available in this release.

`AdyenCheckout` does not re-export the modules it depends on, so import every module whose types you use. The [main README](../../README.md#imports) lists which module contains which type.

## CheckoutConfiguration

`CheckoutConfiguration` is the checkout-wide container for:

- environment and client key
- component-specific configuration objects
- checkout-wide options such as `showsSubmitButton(_:)`
- theming and localization configured through `CheckoutConfiguration`

```swift
let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey
) {
    CardConfiguration()
    AuthenticationConfiguration()
        .requestorAppURL(URL(string: "https://your-domain.example/adyen")!)
}
```

Use the builder closure to register component configuration objects that should apply to the flow.

## Session flow

Use the session flow when your backend starts checkout with `/sessions`.

```swift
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
        // Handle the `CheckoutResult` here.
    },
    onFailure: { error in
        // Handle the `CheckoutError` here.
    }
)
.onBeforeSubmit { data in
    .proceed(data: data, sessionData: nil)
}

let checkout = try await Checkout.setup(
    with: sessionResponse,
    configuration: configuration,
    callbacks: callbacks
)

guard let card = checkout.paymentMethods.regular.first(where: { $0.type == .scheme }) else { return }
let component = try checkout.createPaymentComponent(for: card)
```

The callbacks value requires `onComplete` and `onFailure`; `.onBeforeSubmit` and `.onAction` are optional modifiers.
Modifiers return a copy. Pass the returned value to setup; callbacks cannot be changed on an active checkout.

In session flow, the SDK gets the `amount` from the `/sessions` response.
For card-specific session-controlled settings such as `showStorePaymentMethod(_:)`, `installmentConfiguration(_:)`, and
`showInstallmentAmount`, see [card-session-flow.md](card-session-flow.md).

`Checkout` can:

- create Drop-in with `createDropIn()`
- inspect available regular and stored payment methods with `checkout.paymentMethods`, check availability with `isPaymentMethodAvailable(for:)`, and create an individual payment component with `createPaymentComponent(for:)`
- use `CheckoutCallbacks.onBeforeSubmit(_:)` to inspect or patch shopper data before submit

## Action-only flow

If your app only needs to handle actions, you can set up checkout without a `SessionResponse`:

```swift
let callbacks = ActionOnlyCheckoutCallbacks(
    onAdditionalDetails: { data in
        // Send `data` to your server, which makes a /payments/details request.
        // Return the `resultCode` from the response.
        return .completion(resultCode: resultCode)
    },
    onFailure: { error in
        // Handle the `CheckoutError` here.
    }
)
.onAction { [weak self] actionData, actionViewController in
    self?.present(actionViewController, animated: true)
}
.onComplete { result in
    // Handle the `AdvancedCheckoutResult` here.
}

let checkout = try await Checkout.setup(
    configuration: configuration,
    callbacks: callbacks
)
```

`onAdditionalDetails` can't throw, so handle errors from your server call inside it. Return `.completion(resultCode:)` with the `resultCode` of the `/payments/details` response. Checkout then calls `onComplete` with that result code. See [results and errors](results-and-errors.md#action-only-results).

Call `checkout.handle(action:)` when your backend returns an action. Keep a reference to `checkout` while the action runs.

## Presenting actions

When an action has a view controller for you to present, checkout builds it and hands it to `onAction(_:)` together with an `ActionData` describing the action. Present it from your own UI layer:

```swift
.onAction { [weak self] actionData, actionViewController in
    // Use `actionData.type` to check which action is shown.
    self?.present(actionViewController, animated: true)
}
```

`ActionData.type` is an `ActionType`, a `RawRepresentable` struct with the known values `redirect`, `nativeRedirect`, `threeDS2`, `sdk`, `qrCode`, `await` and `voucher`. It is a struct rather than an enum so that new action types do not break exhaustive `switch` statements in your code. Always handle unknown values.

`onAction(_:)` is a modifier on both callbacks values, not on the checkout object. When you do not set it, checkout presents the action on the payment component that started the flow. The action-only flow has no such component, so it always needs a handler.

`onAction(_:)` is not invoked for every action, only when an action has a view controller for you to present. For example, the SDK presents the 3DS2 challenge itself, so the challenge does not invoke `onAction(_:)`.

Drop-in presents actions within its own navigation stack, so `onAction(_:)` is not invoked for actions raised inside a Drop-in flow.

## Presenting a payment component

`createPaymentComponent(for:)` returns `CheckoutPaymentComponent`. Use its `viewController` for presentation.

```swift
let viewController = component.viewController
let navigationController = UINavigationController(rootViewController: viewController)
viewController.navigationItem.leftBarButtonItem = .init(
    barButtonSystemItem: .cancel,
    target: self,
    action: #selector(cancelPressed)
)

present(navigationController, animated: true)
```

Keep a reference to `checkout` and the component while the shopper pays.

## Using your own submit button

By default, each payment component shows its own submit button. To use your own button instead, hide it with `showsSubmitButton(false)` and call `submit()` on the component:

```swift
let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey
) {
    CardConfiguration()
}
.showsSubmitButton(false)
```

```swift
@objc func payButtonTapped() {
    component.submit()
}
```

For a component with a form, `submit()` validates the form first and only submits when the input is valid.

Some payment methods need no input from the shopper. For those, `requiresUserInteraction` is `false`, and you can call `submit()` without presenting the component:

```swift
if component.requiresUserInteraction {
    present(UINavigationController(rootViewController: component.viewController), animated: true)
} else {
    component.submit()
}
```

Drop-in ignores `showsSubmitButton(_:)` and always shows its own submit buttons.

## Payment methods

After setup, `checkout.paymentMethods.regular` and `checkout.paymentMethods.stored` contain the payment methods of the session. Pass one of them to `createPaymentComponent(for:)`. Use `isPaymentMethodAvailable(for:)` to check whether a payment method can be used on the current device and with your configuration before you show it:

```swift
if let applePay = checkout.paymentMethods.regular.first(where: { $0.type == .applePay }),
   checkout.isPaymentMethodAvailable(for: applePay) {
    let component = try checkout.createPaymentComponent(for: applePay)
    present(UINavigationController(rootViewController: component.viewController), animated: true)
}
```

`createPaymentComponent(for:)` throws a `CheckoutError` with the `.paymentMethodFailure` code when the payment method is not in this checkout, is not supported yet, or can't be used on this device. See [payment methods](payment-methods.md) for the supported payment methods.

## Drop-in

`createDropIn()` creates Drop-in with all supported payment methods of the session. See [drop-in.md](drop-in.md).

## Analytics

The SDK sends analytics to Adyen to help improve checkout. To send only the initial analytics call and no further events, pass `AnalyticsConfiguration(isEnabled: false)` to `CheckoutConfiguration`:

```swift
let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey,
    analyticsConfiguration: AnalyticsConfiguration(isEnabled: false)
) {
    CardConfiguration()
}
```

## Theme

For the full `CheckoutTheme` guide and the supported color overrides, see [theme.md](theme.md).

## Localization

Use `localizationProvider(_:)` on `CheckoutConfiguration` for programmatic string overrides across the checkout flow:

```swift
struct DemoLocalizationProvider: CheckoutLocalizationProvider {
    func localizedString(_ key: CheckoutLocalizationKey, locale: Locale) -> String? {
        switch (key, locale.language.languageCode?.identifier) {
        case (.cardNumber, "en"):
            return "Custom Card Number"
        case (.cardSecurityCodeLabel, "en"):
            return "Custom CVC"
        default:
            return nil
        }
    }
}

let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey
) {
    CardConfiguration()
}
.localizationProvider(DemoLocalizationProvider())
```

Use app-bundle `.strings` or `.xcstrings` files when you want to add a fully new language. Use `localizationProvider(_:)` when you want targeted runtime overrides. See [localization.md](localization.md) for the lookup order and the supported languages.

## Redirect return URLs

Pass incoming URLs to the SDK so active redirect actions can resume after the shopper returns from a browser or external app.

**UIKit - AppDelegate:**

```swift
func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
    Checkout.handleReturn(url: url)
    return true
}
```

**UIKit - SceneDelegate:**

```swift
func scene(_ scene: UIScene, openURLContexts contexts: Set<UIOpenURLContext>) {
    guard let url = contexts.first?.url else { return }
    Checkout.handleReturn(url: url)
}
```

**SwiftUI:**

```swift
ContentView()
    .onOpenURL { url in Checkout.handleReturn(url: url) }
```

It is safe to pass all incoming URLs; any URL not belonging to an active checkout redirect is ignored.

## Logging

Nothing is logged by default. To enable logging, set a log level, for example, in your `AppDelegate`:

```swift
Checkout.setLogLevel(.verbose)
```

`.verbose` logs everything the SDK logs, including networking. `.off`, the default, disables logging. The level applies to the whole app and can be set at any time, also before `Checkout.setup(...)`. It does not affect analytics.

`.verbose` can include sensitive data: it logs request URLs with the client key, and request and response headers and bodies. Only use it during development.

## Next steps

- [Drop-in](drop-in.md)
- [Card component overview](card.md)
- [Card component: session flow](card-session-flow.md)
- [Apple Pay](apple-pay.md)
- [Other payment methods](payment-methods.md)
- [Results and errors](results-and-errors.md)
- [Checkout theme](theme.md)
- [Localization](localization.md)
- [Client-side encryption](encryption.md)
- [Migration notes](../../MIGRATION.md)
