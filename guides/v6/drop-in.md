# Drop-in

Drop-in provides payment method selection, payment forms, and action screens in one UI. In v6, create it from a session-backed `Checkout`. Your app presents Drop-in and receives the payment outcome through `CheckoutCallbacks`. This guide targets 6.0.0-alpha.2. Start with [v6 foundations](README.md) for installation and session setup.

## Imports

`DropInConfiguration` belongs to `AdyenDropIn`. The checkout entry point and wrapper belong to `AdyenCheckout`.

```swift
import Adyen
import AdyenCheckout
import AdyenDropIn
import UIKit
```

## Configure Drop-in

Register `DropInConfiguration` in the checkout configuration builder:

```swift
let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey
) {
    DropInConfiguration()
        .hideStoredPaymentMethods(false)
        .startWithLastStoredPaymentMethod(true)
}
```

This example uses the defaults. You can omit `DropInConfiguration()` when those defaults suit your app.
Register payment method configurations in the same builder when needed. For example, [Apple Pay](apple-pay.md) needs an `ApplePayConfiguration`; [cards](card.md) have a default configuration you can customize.

| Builder | Default | Behavior |
| --- | --- | --- |
| `hideStoredPaymentMethods(_:)` | `false` | Hides stored payment methods from the payment method list when `true`. It does not hide the preselected stored payment method screen. |
| `startWithLastStoredPaymentMethod(_:)` | `true` | Starts with the first supported stored payment method returned by the session, on a preselected screen. Set it to `false` to start without that screen. |

Builders return modified copies. To hide stored payment methods throughout the initial selection flow, use both `hideStoredPaymentMethods(true)` and `startWithLastStoredPaymentMethod(false)`.

Checkout-wide [theme](theme.md) and [localization](localization.md) settings also apply to Drop-in.
`CheckoutConfiguration.showsSubmitButton(false)` is ignored by Drop-in. Drop-in keeps the submit buttons for the screens it owns.

## Set up and present Drop-in

Use the configuration above and the `SessionResponse` returned by your server. Run setup and presentation on the main actor:

```swift
let callbacks = CheckoutCallbacks(
    onComplete: { [weak self] result in
        self?.dropIn?.viewController.dismiss(animated: true)
        // Handle the payment result here.
    },
    onFailure: { [weak self] error in
        self?.dropIn?.viewController.dismiss(animated: true)
        // Handle the error here. `error.code` is `.cancelled` when the shopper cancels Drop-in.
    }
)

let checkout = try await Checkout.setup(
    with: sessionResponse,
    configuration: configuration,
    callbacks: callbacks
)
self.checkout = checkout

let dropIn = try checkout.createDropIn()
self.dropIn = dropIn
present(dropIn.viewController, animated: true)
```

Keep `checkout` and `dropIn` as properties for the duration of the flow. Here, `self` is the presenting view controller. Dismissing `dropIn.viewController` does nothing when Drop-in is already gone, so it is safe to call in every callback.
`CheckoutDropInComponent.viewController` is non-optional and already contains Drop-in's navigation controller. Present it directly, without wrapping it in another navigation controller.

Setup and creation can throw. Catch those errors in your app; they are not delivered through the callbacks.
`createDropIn()` throws `CheckoutError` with `.paymentMethodFailure` when no supported payment methods are available.

## Payment method selection

Drop-in uses the payment methods from the current session. It filters out unsupported methods and methods that are unavailable with your configuration or on the current device. For example, Apple Pay must have a valid configuration and pass the device and wallet availability checks.

Stored payment methods must support shopper-present payments to appear. By default, the first supported stored payment method opens on the preselected screen. The shopper can use it or choose other payment options. The SDK uses the response order, not a locally recorded payment history.

When the session has exactly one supported regular payment method and no supported stored payment methods, Drop-in skips the list and opens that payment method's component directly. Otherwise, it shows the payment method list unless the preselected screen takes priority.

See [payment methods](payment-methods.md) for supported methods and standalone component availability.

## Actions and vouchers

Drop-in handles actions from its payment attempt and presents their UI within the Drop-in flow. You do not need to present those action screens yourself. `CheckoutCallbacks.onAction(_:)` is not called for these actions.

Closing a voucher with the Cancel button dismisses Drop-in and calls `onComplete`, not `onFailure`. The result code is the code from the payment response that returned the voucher, typically `.presentToShopper`. BACS Direct Debit mandates follow the same behavior because they are shown as vouchers.

A completed UI flow does not necessarily mean the payment is authorised. Inspect `CheckoutResult.resultCode` and use your server to confirm the payment status. See [results and errors](results-and-errors.md) and the [migration notes](../../MIGRATION.md).

## Remove stored payment methods

Drop-in supports stored payment method removal in session flow when the session enables the removal button (`showRemovePaymentMethodButton` in the session setup response).
There is no public `DropInConfiguration` builder or removal callback to enable or implement it locally.

When stored methods are visible and removal is enabled, the stored-method section provides a management screen.
The shopper selects a method and confirms removal. The SDK sends the disable request through the session and removes the method from the displayed list after the request succeeds.
If the request fails, the management screen shows an error and keeps the method in the list. This error does not end checkout or call `onFailure`.

Use your [localization provider](localization.md) to customize the stored payment method management strings.

## Completion, failure, and cancellation

- `onComplete` receives `CheckoutResult` when the session returns a final result, or when the shopper closes a voucher.
- `onFailure` receives `CheckoutError` for payment or action failures.
- When the shopper closes Drop-in, Drop-in dismisses itself and then calls `onFailure` with `error.code == .cancelled`. This happens with the Cancel button of the payment method list, of the preselected payment method screen and of a payment form shown as Drop-in's root, and when the shopper closes the web page of a redirect. Backing out of an individual payment form instead returns to payment method selection without ending checkout.

Dismiss Drop-in in your completion and failure handlers, as in the example above. Drop-in doesn't dismiss itself after a payment result or a failure. It dismisses itself when the shopper closes it or closes a voucher, so it may already be gone when your callback runs. For a cancellation, `onFailure` runs after the dismissal has finished, so you can present your own UI from it.

## Next steps

- [Apple Pay](apple-pay.md)
- [Card configuration](card.md)
- [Results and errors](results-and-errors.md)
- [Checkout theme](theme.md)
