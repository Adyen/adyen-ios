# Card component

This guide covers the shared card component API in v6. For flow-specific setup, use:

- [Card component: session flow](card-session-flow.md)

For the shared v6 concepts, see [README.md](README.md).

## Imports

Import the modules used by the card guides:

```swift
import Adyen
import AdyenActions
import AdyenCard
import AdyenCheckout
```

## Configure the card component

Register `CardConfiguration` inside `CheckoutConfiguration`:

```swift
let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey
) {
    CardConfiguration()
        .showCardholderName(true)
        .showStorePaymentMethod(true)
        .showSecurityCode(true)
        .showSecurityCodeForStoredCard(true)
        .supportedCardBrands([.visa, .masterCard])
        .billingAddressMode(.full())
}
```

### Public `CardConfiguration` builders

| API | Purpose |
| --- | --- |
| `showCardholderName(_:)` | Show or hide the cardholder name field. |
| `showStorePaymentMethod(_:)` | Show or hide the “store payment method” toggle. |
| `showSecurityCode(_:)` | Show or hide the security code field for regular cards. |
| `showSecurityCodeForStoredCard(_:)` | Show or hide the security code field for stored cards. |
| `showCardScanner(_:)` | Show or hide the card scanner button in the card number field. Defaults to `true`. |
| `koreanAuthenticationVisibility(_:)` | Configure Korean card authentication field visibility. |
| `socialSecurityNumberVisibility(_:)` | Configure CPF/CNPJ visibility for Brazilian cards. |
| `supportedCardBrands(_:)` | Override the card brands exposed by the payment method response. |
| `installmentConfiguration(_:)` | Configure installments. Not shown for debit card payment methods. |
| `billingAddressMode(_:)` | Control billing address collection. |
| `shopperInformation(_:)` | Prefill shopper details. |

In the [session flow](card-session-flow.md), the session decides whether the “store payment method” toggle and installments are shown. `showStorePaymentMethod(_:)` and `installmentConfiguration(_:)` are replaced by the values of the session. For details, see [card-session-flow.md](card-session-flow.md).

## Billing address

`billingAddressMode(_:)` takes a `BillingAddressMode`:

| Mode | Behavior |
| --- | --- |
| `.none` | No billing address fields. This is the default. |
| `.postalCode(hideForCardBrands:)` | Only a postal code field. |
| `.full(supportedCountryCodes:hideForCardBrands:)` | A full address form. `supportedCountryCodes` is a `Set<String>` of ISO 3166-1 alpha-2 codes that limits the country picker. An empty set allows all countries. |
| `.lookup(hideForCardBrands:)` | An address search backed by your own address service. See [Address lookup callbacks](#address-lookup-callbacks). |

Use `hideForCardBrands` to hide the billing address fields for the given card brands. The fields are hidden once BIN lookup confirms the brand. On cards with more than one brand, they follow the brand the shopper selects:

```swift
CardConfiguration()
    .billingAddressMode(.full(supportedCountryCodes: ["NL", "BE"], hideForCardBrands: [.americanExpress]))
```

## Prefill shopper details

Use `shopperInformation(_:)` to prefill fields you already know. The card component uses the billing address, the cardholder name and the social security number:

```swift
let shopperInformation = PrefilledShopperInformation(
    billingAddress: PostalAddress(
        city: "Amsterdam",
        country: "NL",
        houseNumberOrName: "6-50",
        postalCode: "1011 DJ",
        street: "Simon Carmiggeltstraat"
    ),
    socialSecurityNumber: "12345678901",
    card: .init(holderName: "J. Smith")
)

CardConfiguration()
    .showCardholderName(true)
    .shopperInformation(shopperInformation)
```

## Card scanner

The card component includes a card scanner from `AdyenCardScanner`. When scanning is available, the card number field shows a scan button, and the scanned card number and expiry date are filled in for the shopper.

The button is shown on devices with a camera. Add `NSCameraUsageDescription` to your app's `Info.plist`, because the scanner uses the camera. Without it, opening the scanner stops with an assertion failure in debug builds. In release builds, iOS terminates the app when the scanner requests camera access. To hide the button, use `showCardScanner(false)`. The scanner is then not set up at all.

For using the scanner in your own UI, see the [AdyenCardScanner README](../../AdyenCardScanner/README.md).

## Card callbacks

Keep component configuration in `CardConfiguration`. Put event handlers in `CardCallbacks`, inside the
trailing additional callbacks block of `CheckoutCallbacks`:

```swift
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
```

- `onBinChange(_:)` receives the BIN prefix as the shopper enters the card number.
- `onBinLookup(_:)` receives issuing-country and detected-brand information from BIN lookup.

Modifiers return copies. The additional callbacks block supports `if` and `if`/`else`. If you include the
same callback type more than once, the last whole value wins; its handlers are not merged with earlier values.
The callbacks reach both standalone card components and cards presented inside Drop-in.
All card and address callbacks are `@MainActor @Sendable` and run on the main actor.

## Address lookup callbacks

Enable lookup in the card configuration:

```swift
CardConfiguration()
    .billingAddressMode(.lookup())
```

Then include `AddressCallbacks` in the same checkout callbacks block:

```swift
let callbacks = CheckoutCallbacks(
    onComplete: { result in
        // Handle the `CheckoutResult` here.
    },
    onFailure: { error in
        // Handle the `CheckoutError` here.
    }
) {
    AddressCallbacks(onAddressLookup: { query in
        // Search your address service for `query` and return the matches.
        return []
    })
    .onAddressSelected { result in
        // Optionally fetch the complete address for `result` from your address service.
        return result.postalAddress
    }
}
```

`onAddressLookup` is required and returns matching `AddressLookupResult` values. The optional
`onAddressSelected(_:)` modifier can retrieve a complete `PostalAddress` for a partial result.
Without it, the selected result's postal address is used as-is. Both closures start on the main actor,
so await your address service rather than doing slow synchronous work in them.

`BillingAddressMode.lookup(hideForCardBrands:)` contains configuration only. When lookup is enabled
without `AddressCallbacks`, `Checkout.setup` throws `CheckoutError` with the `.invalidConfiguration` code.

## 3D Secure configuration

3DS2-specific settings are configured with `AuthenticationConfiguration`, not `CardConfiguration`.

Use `requestorAppURL(_:)` when you support 3DS2 out-of-band challenges:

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

## Flow guides

- Use [card-session-flow.md](card-session-flow.md) when your backend starts checkout with `/sessions`.
- Use [drop-in.md](drop-in.md) to show the card form together with the other payment methods.

## Stored cards

If your checkout flow returns stored payment methods, select a stored card from `checkout.paymentMethods.stored` and pass it to `createPaymentComponent(for:)`:

```swift
guard let storedCard = checkout.paymentMethods.stored
    .compactMap({ $0 as? StoredCardPaymentMethod })
    .first else { return }

let component = try checkout.createPaymentComponent(for: storedCard)
```

For stored cards:

- `createPaymentComponent(for:)` looks up the stored card you selected from the current checkout flow by its `id`.
- `showSecurityCodeForStoredCard(_:)` controls whether the shopper should enter CVC again.
- theme settings configured on `CheckoutConfiguration` still apply. See [theme.md](theme.md).
- localization settings configured on `CheckoutConfiguration` still apply. See [localization.md](localization.md).

## Related docs

- [v6 foundations](README.md)
- [Card component: session flow](card-session-flow.md)
- [Checkout theme](theme.md)
- [Results and errors](results-and-errors.md)
- [Client-side encryption](encryption.md), if you build your own card form
- [Migration notes](../../MIGRATION.md)
