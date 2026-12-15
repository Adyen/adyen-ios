# Apple Pay

Use Apple Pay with a session-backed `Checkout` to present Apple's payment sheet and submit the authorised token through the SDK. Your app supplies a payment request and can update the sheet through optional callbacks. This guide targets 6.0.0-alpha.2. Start with [v6 foundations](README.md) for installation and session setup.

## Prerequisites

- Enable the Apple Pay capability for your app in Xcode.
- Create an Apple Pay identifier in your Apple developer account and associate it with your app.
- Enable Apple Pay with Adyen for your integration and complete the required certificate setup.
- Have your server create a session that includes Apple Pay as a payment method.

Use the identifier configured for your app in `PKPaymentRequest.merchantIdentifier`. See [Adyen's Apple Pay setup documentation](https://docs.adyen.com/payment-methods/apple-pay/) for account and certificate setup.

## Imports

`ApplePayConfiguration`, `ApplePayCallbacks`, and `ApplePayButtonAppearance` belong to `AdyenComponents`.
Import PassKit for Apple's payment request and update types:

```swift
import Adyen
import AdyenCheckout
import AdyenComponents
import PassKit
import UIKit
```

## Build the payment request

Create a request using your identifier, country, currency, and order total. This example uses a total of EUR 10.00:

```swift
let paymentRequest = PKPaymentRequest()
paymentRequest.merchantIdentifier = "merchant.com.example.app"
paymentRequest.countryCode = "NL"
paymentRequest.currencyCode = "EUR"
paymentRequest.merchantCapabilities = [.capability3DS, .credit, .debit]
paymentRequest.paymentSummaryItems = [
    PKPaymentSummaryItem(label: "Your app", amount: NSDecimalNumber(string: "10.00"))
]

let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey
) {
    try ApplePayConfiguration(paymentRequest: paymentRequest)
        .allowOnboarding(true)
        .buttonAppearance(
            ApplePayButtonAppearance(
                buttonType: .buy,
                buttonStyle: .black,
                cornerRadius: 8
            )
        )
}
```

Replace the example values with your app's settings and order details. The last summary item is the grand total.
The SDK sets `supportedNetworks` from the Apple Pay payment method's supported brands. You do not need to set it yourself.
The SDK can mutate the supplied `PKPaymentRequest`, so use a separate request for each checkout flow.

`ApplePayConfiguration(paymentRequest:)` throws `CheckoutError` with `.invalidConfiguration` when:

- The identifier is empty.
- The country or currency code is invalid.
- There are no summary items.
- The final total is negative.
- A summary item has a `notANumber` amount.

Catch configuration errors before setting up checkout.

### Onboarding and button appearance

`allowOnboarding(true)` is the default. It allows Apple Pay when the device supports it, even if the shopper needs to add a supported card to Wallet.
With `allowOnboarding(false)`, Apple Pay is unavailable when Wallet cannot pay with any supported network. Onboarding does not make Apple Pay available on unsupported devices or when there are no supported networks.

`buttonAppearance(_:)` configures the SDK's Apple Pay button. `ApplePayButtonAppearance` defaults to `.plain` button type, `.automatic` style, and no custom corner radius.
Both configuration builders return modified copies.

## Register Apple Pay callbacks

Add `ApplePayCallbacks` to the additional-callbacks builder of `CheckoutCallbacks`:

```swift
let callbacks = CheckoutCallbacks(
    onComplete: { [weak self] result in
        self?.dismiss(animated: true)
        // Handle the payment result here.
    },
    onFailure: { [weak self] error in
        self?.dismiss(animated: true)
        // Handle the error here.
    }
) {
    ApplePayCallbacks()
        .onAuthorize { _ in
            PKPaymentAuthorizationResult(status: .success, errors: nil)
        }
        .onSelectShippingContact { _, summaryItems in
            PKPaymentRequestShippingContactUpdate(paymentSummaryItems: summaryItems)
        }
        .onSelectShippingMethod { _, summaryItems in
            PKPaymentRequestShippingMethodUpdate(paymentSummaryItems: summaryItems)
        }
        .onChangeCouponCode { _, summaryItems in
            PKPaymentRequestCouponCodeUpdate(paymentSummaryItems: summaryItems)
        }
        .onSelectPaymentMethod { _, summaryItems in
            PKPaymentRequestPaymentMethodUpdate(paymentSummaryItems: summaryItems)
        }
}
```

This example accepts authorization and leaves the summary items unchanged. Replace the closures with your validation and pricing logic as needed.
All handlers are optional, asynchronous, `@MainActor`, and `@Sendable`. The builder methods return copies.
The callbacks apply to both standalone Apple Pay and Apple Pay inside [Drop-in](drop-in.md).

| Callback | When called | Return type |
| --- | --- | --- |
| `onAuthorize(_:)` | After the shopper authorizes payment, before the SDK submits it. Receives `PKPayment`. | `PKPaymentAuthorizationResult` |
| `onSelectShippingContact(_:)` | When the shopper selects a shipping contact. Receives `PKContact` and the current summary items. | `PKPaymentRequestShippingContactUpdate` |
| `onSelectShippingMethod(_:)` | When the shopper selects a shipping method. Receives `PKShippingMethod` and the current summary items. | `PKPaymentRequestShippingMethodUpdate` |
| `onChangeCouponCode(_:)` | When the shopper enters or changes a coupon code. Receives the code and the current summary items. | `PKPaymentRequestCouponCodeUpdate` |
| `onSelectPaymentMethod(_:)` | When the shopper selects a payment method in the sheet. Receives `PKPaymentMethod` and the current summary items. | `PKPaymentRequestPaymentMethodUpdate` |

Enable the relevant fields on `PKPaymentRequest` for shipping or coupon events, such as `requiredShippingContactFields`, `shippingMethods`, and `supportsCouponCode`.

Without `onAuthorize`, the SDK submits a valid token directly. Returning `.failure` prevents submission. Include errors in the authorization result when the shopper should correct details and retry in the sheet. Returning `.success` permits submission; it does not mean your server has authorised the payment.

Without a sheet update handler, the SDK returns the current summary items unchanged.
A successful update with non-empty, valid summary items replaces the current items. A failed update or an empty list keeps the previous items.
Invalid amounts or a negative final total in an update end the sheet and report a configuration error through `onFailure`.

## Amount and session consistency

The Apple Pay sheet displays `paymentRequest.paymentSummaryItems`. The SDK does not replace its total with the session amount when creating the component.
Keep the request's total and currency aligned with the amount and currency in your server's session.

Sheet callbacks can change the displayed total, but they do not automatically update the amount on your server.
If shipping, discounts, or payment method selection change the price, update your server-side session too.
You can use `CheckoutCallbacks.onBeforeSubmit(_:)` to call your server and return the updated session data with `.proceed(data:sessionData:)` before submission. See [Check data before submission](results-and-errors.md#check-data-before-submission).

## Check availability and present the component

After creating the configuration and callbacks above, set up checkout and check Apple Pay availability:

```swift
let checkout = try await Checkout.setup(
    with: sessionResponse,
    configuration: configuration,
    callbacks: callbacks
)
self.checkout = checkout

guard let applePay = checkout.paymentMethods.regular.first(where: { $0.type == .applePay }),
      checkout.isPaymentMethodAvailable(for: applePay) else { return }

let component = try checkout.createPaymentComponent(for: applePay)
self.component = component
present(component.viewController, animated: true)
```

Run this code on the main actor. Keep `checkout` and `component` as properties while the payment is in progress.
Availability checks include whether the session offers Apple Pay, whether a configuration is present, and whether the device and wallet can use it.
The check does not open a sheet or send analytics.

`CheckoutPaymentComponent.viewController` is non-optional. For Apple Pay, it contains the SDK's Apple Pay button. Tapping that button opens the payment sheet.
Creation can still throw, so catch setup and creation errors in your app.

## Use your own Apple Pay button

For a standalone component, add `.showsSubmitButton(false)` to your checkout configuration before setup:

```swift
let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey
) {
    try ApplePayConfiguration(paymentRequest: paymentRequest)
}
.showsSubmitButton(false)
```

Create and retain the component as above. Its view controller is empty in this mode, so you do not need to present it.
Use a PassKit Apple Pay button in your own UI and call this from its tap handler:

```swift
component.submit()
```

`submit()` opens the Apple Pay sheet and does nothing while a sheet is already open.
Apple Pay still requires shopper interaction to authorize the payment. Do not use `requiresUserInteraction` to decide whether your custom button may call `submit()`.
Drop-in ignores `.showsSubmitButton(false)` and keeps its own Apple Pay button.

## Results, errors, and cancellation

The SDK waits for the backend payment result, shows success or failure on the Apple Pay sheet, and dismisses that sheet before calling the checkout result callback.
Dismiss any remaining component or app-owned presentation yourself in `onComplete` and `onFailure`.

- `onComplete` receives the session's `CheckoutResult`. Inspect the result code rather than assuming every completed flow is successful.
- `onFailure` receives `.cancelled` when the shopper closes the sheet without submission.
- Unsupported device or wallet conditions and invalid payment tokens map to `.paymentMethodFailure`.
- A missing configuration, an invalid payment request, or invalid summary-item updates map to `.invalidConfiguration`.

Setup and component creation errors are thrown to your caller, not delivered through these callbacks.
Inside Drop-in, cancelling the Apple Pay sheet can return to payment method selection instead of ending the entire checkout.
See [results and errors](results-and-errors.md) and [migration notes](../../MIGRATION.md).

## Next steps

- [Drop-in](drop-in.md)
- [Payment methods](payment-methods.md)
- [Results and errors](results-and-errors.md)
- [Session flow](card-session-flow.md)
