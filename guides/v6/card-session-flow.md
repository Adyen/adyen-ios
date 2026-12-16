# Card component: session flow

Use this guide when your backend starts checkout with `/sessions`.

For shared card configuration, see [card.md](card.md). For shared v6 concepts, see [README.md](README.md).

## When to use session flow

Use session flow when you want Adyen to manage the checkout flow from a `SessionResponse`.

Import the modules used in this example:

```swift
import Adyen
import AdyenActions
import AdyenCard
import AdyenCheckout
```

## Example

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
) {
    CardCallbacks()
        .onBinChange { bin in
            // Handle the new BIN here.
        }
        .onBinLookup { data in
            // Handle the BIN lookup result here.
        }
}

let checkout = try await Checkout.setup(
    with: sessionResponse,
    configuration: configuration,
    callbacks: callbacks
)

let cards = checkout.paymentMethods.regular
    .compactMap { $0 as? CardPaymentMethod }
    .filter { $0.type == .scheme }
guard let card = cards.first(where: { $0.fundingSource == .debit }) ?? cards.first else { return }

let component = try checkout.createPaymentComponent(for: card)
```

## Session-controlled card settings

When you use `/sessions`, some card settings are determined by the session instead of component-level `CardConfiguration` builders:

- `showStorePaymentMethod(_:)` cannot be overridden from `CardConfiguration`. Set the server-side `/sessions` request parameter `storePaymentMethodMode` when creating the session. `askForConsent` shows the toggle, while `enabled` and `disabled` hide it.
- Installments, including whether the installment amount is shown, are also determined by the session. Set `installmentOptions` and `showInstallmentAmount` in your `/sessions` request. `installmentConfiguration(_:)` on `CardConfiguration` has no effect in the session flow. Installments are not shown for card payment methods with a `debit` funding source.

Configure these values in your `/sessions` request and do not rely on component-level values to override them.

Optionally apply `.theme(...)` and `.localizationProvider(...)` on `CheckoutConfiguration` before calling `Checkout.setup(...)`. See [theme.md](theme.md) and [localization.md](localization.md).

`onComplete` receives a `CheckoutResult`. Check the payment outcome on your server with the `sessionId` and `sessionResult`. See [results-and-errors.md](results-and-errors.md).

## Complete working example

- [Demo/Common/IntegrationExamples/Session/Components/CardComponentExample.swift](../../Demo/Common/IntegrationExamples/Session/Components/CardComponentExample.swift)

## Related docs

- [Card component overview](card.md)
- [Checkout theme](theme.md)
- [Results and errors](results-and-errors.md)
- [Drop-in](drop-in.md)
- [Migration notes](../../MIGRATION.md)
