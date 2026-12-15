# Payment methods

Use `Checkout` to create individual payment components from your session's payment methods, or let [Drop-in](drop-in.md) show the supported methods for you. This guide covers the non-card methods available in v6.0.0-alpha.2. Other payment methods are still being migrated. A `PaymentMethodType` constant alone does not mean that a payment component is supported.

## Imports and modules

Link `AdyenCheckout` for the checkout entry point. Its dependencies include `AdyenComponents`, `AdyenUI`, `AdyenActions`, `AdyenCard`, `AdyenTwint` and `AdyenDropIn`. Add `AdyenWeChatPay` separately if you need WeChat Pay actions.

Import the modules whose public types you use. `AdyenCheckout` does not re-export their declarations:

```swift
import Adyen
import AdyenActions
import AdyenCheckout
import AdyenComponents
import UIKit
```

The examples below assume you have a session-based `checkout`. See [session setup](card-session-flow.md).

## List and check payment methods

`checkout.paymentMethods` returns the regular methods in the current checkout. Each `PaymentMethod` exposes `type` and `name`. Check availability before showing a method in your own selection UI:

```swift
let availableMethods = checkout.paymentMethods.filter { method in
    checkout.isPaymentMethodAvailable(for: method.type)
}

for method in availableMethods {
    // Show `method.name` in your payment method list.
}
```

`isPaymentMethodAvailable(for:)` returns `false` when the type is missing from the current checkout, is unsupported, or its device or configuration requirements are not met. Issuer-list methods need at least one issuer. Apple Pay also checks wallet and configuration requirements. Availability is a snapshot, so still handle errors when creating a component.

Create a component with a `PaymentMethodType`, not a raw string. The `String` overload selects a stored method by identifier:

```swift
guard checkout.isPaymentMethodAvailable(for: .blik) else { return }
let component = try checkout.createPaymentComponent(for: .blik)
present(component.viewController, animated: true)
```

Retain the checkout and any component you present for the duration of the flow.

## BLIK

- Type: `.blik`.
- Module: `AdyenComponents`.
- Configuration: no method-specific public configuration is needed.

The shopper enters a six-digit BLIK code and submits the form. If the session returns an await action, the SDK shows a waiting screen and polls for confirmation. The action screen's text is shared across payment methods. See [localization](localization.md).

## ACH Direct Debit

- Type: `.achDirectDebit`.
- Module: `AdyenComponents`.
- Configuration: `ACHDirectDebitConfiguration`.

The form collects the account holder name, bank account number and routing number. It can also show a billing address and a toggle to store the details.

```swift
let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey
) {
    ACHDirectDebitConfiguration()
        .shopperInformation(PrefilledShopperInformation(
            billingAddress: PostalAddress(country: "US")
        ))
        .showStorePaymentMethod(true)
        .showBillingAddress(true)
        .billingAddressCountryCodes(["US", "PR"])
}
```

| Builder | Behavior |
| --- | --- |
| `shopperInformation(_:)` | Provide shopper information. The ACH form uses its billing address for prefilling. |
| `showStorePaymentMethod(_:)` | Show the store-details toggle. The session's setting takes precedence in session flow. |
| `showBillingAddress(_:)` | Show or hide the billing address. The default is `true`. |
| `billingAddressCountryCodes(_:)` | Restrict billing countries with uppercase ISO 3166-1 alpha-2 codes. The default is `["US", "PR"]`; an empty array allows all countries. |

The SDK encrypts the account and routing numbers before submission. Follow the checkout completion callbacks for the result rather than assuming form submission completes the payment.

## BACS Direct Debit

- Type: `.bacsDirectDebit`.
- Module: `AdyenComponents`.
- Configuration: no method-specific public configuration is needed.

The shopper enters the holder name, bank account number, sort code and email address, then accepts both consent toggles. The SDK can show the returned mandate as a voucher action. Closing that mandate in Drop-in calls `onComplete` with the session's result code, typically `.presentToShopper`, not `onFailure` with `.cancelled`. See [results and errors](results-and-errors.md).

## Apple Pay

- Type: `.applePay`.
- Module: `AdyenComponents`.
- Configuration: `ApplePayConfiguration`.

The shopper uses the system Apple Pay sheet. For payment request configuration, callbacks and availability, see [Apple Pay](apple-pay.md).

## Issuer-list methods

- Types: `.entercash`, `.eps`, `.dotpay`, `.onlineBankingPL`, `.openBankingUK`, `.molPayEBankingFPXMY`, `.molPayEBankingTH` and `.molPayEBankingVN`.
- `.payByBank` uses an issuer list when the response includes `issuers`. Otherwise it uses a generic component.
- Module: `AdyenComponents`.
- Configuration: no public issuer-list configuration is needed.

The shopper selects an issuer from the list. A method with no issuers is unavailable and cannot be created. Any redirect returned by the session is handled by `AdyenActions`. Forward incoming return URLs to `Checkout.handleReturn(url:)` from your app's URL entry points.

## Generic and instant methods

- Examples: `.ideal`, `.payPal` and `.payByBank` without an issuer list.
- Other types decoded as `GenericPaymentMethod` also use this component.
- Module: `AdyenUI`, with dispatch through `AdyenCheckout` and `AdyenComponents`.
- Configuration: no method-specific public configuration is needed.

These components collect no payment details. Their view controller shows a payment button, and `requiresUserInteraction` is `false`. You can skip that screen and submit directly. The session can still return an action such as a redirect, QR code, voucher or waiting screen. The initial submission is not necessarily the payment's final outcome.

```swift
guard checkout.isPaymentMethodAvailable(for: .payPal) else { return }
let component = try checkout.createPaymentComponent(for: .payPal)
if component.requiresUserInteraction {
    present(component.viewController, animated: true)
} else {
    component.submit()
}
```

Use the types returned by your session and check availability. Do not assume every non-card method uses a generic component.

## Twint

- Type: `.twint`.
- Modules: `AdyenTwint` for the payment component and `AdyenActions` for the SDK action.
- Configuration: `TwintActionConfiguration` in `AdyenActions`.

The payment component shows a payment button. The SDK action opens a Twint app. When more than one app is available, it shows an app chooser. After the shopper returns, the SDK polls for the result. Test this flow on a physical device.

Register the action configuration before setting up checkout:

```swift
let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey
) {
    TwintActionConfiguration(callbackAppScheme: "your-app")
        .maxIssuerNumber(39)
}
```

Configure your app as follows:

1. Register `your-app` in your app's URL types (`CFBundleURLTypes` in `Info.plist`). Pass only the scheme to `callbackAppScheme`, not `your-app://` or a full URL.
2. Add `twint-issuer1` through `twint-issuer39`, plus `twint-extended`, to `LSApplicationQueriesSchemes`.
3. Set `maxIssuerNumber(_:)` to the highest issuer number you list. The underlying Twint SDK clamps the value to 0 through 39. `twint-extended` enables discovery of apps above issuer 39.
4. Forward incoming URLs to `Checkout.handleReturn(url:)`.

If you set a maximum below 39, the chooser can include apps above that maximum up to 39 even when they are not installed. If fetching app configurations fails with an empty cache, those apps cannot be found by probing. Listing all 39 issuer schemes avoids that gap.

## Stored payment methods

`checkout.storedPaymentMethods` returns the methods stored for the current checkout. Choose one from your own UI, then pass its `identifier` to the `String` overload:

```swift
guard let storedMethod = checkout.storedPaymentMethods.first else { return }
let component = try checkout.createPaymentComponent(for: storedMethod.identifier)
if component.requiresUserInteraction {
    present(component.viewController, animated: true)
} else {
    component.submit()
}
```

Stored cards use the card component and `CardConfiguration` in `AdyenCard`. See [stored cards](card.md#stored-cards).

Other stored methods use a generic stored component from `AdyenUI`. It needs no method-specific configuration and submits the stored identifier without collecting more details. Its view controller shows a payment button, and `requiresUserInteraction` is `false`. Checkout-wide theme and localization apply to both stored component paths.

## WeChat Pay actions

- Action payment method type: `.weChatPaySDK`.
- Modules: `AdyenActions` and the separately linked `AdyenWeChatPay`.
- Configuration: no public WeChat Pay configuration is needed.

The action handler dynamically loads its implementation from `AdyenWeChatPay`. It opens the WeChat app and returns additional details after the shopper comes back. Use a physical device with a supported WeChat app installed. Add `weixin`, `weixinULAPI` and `weixinURLParamsAPI` within the first 50 `LSApplicationQueriesSchemes` entries, and forward incoming URLs to `Checkout.handleReturn(url:)`.

This is action support, not a payment component: `Checkout` does not currently create a regular component for `.weChatPaySDK`. To handle an action supplied by your server, use `ActionOnlyCheckout.handle(action:)`. See [the action-only result path](results-and-errors.md#action-only-results).

## Next steps

- [Checkout foundations](README.md)
- [Drop-in](drop-in.md)
- [Apple Pay](apple-pay.md)
- [Results and errors](results-and-errors.md)
- [Migration notes](../../MIGRATION.md)
