#  Migration Notes

## 6.0.0-alpha.2

This section lists every change since `6.0.0-alpha.1`. If you are migrating from v5, start with [Migrating from v5 to v6](#migrating-from-v5-to-v6).

### CocoaPods

- CocoaPods is no longer supported. `5.27.0` is the last v5 version and `6.0.0-alpha.1` the last v6 version available on CocoaPods. To get newer versions, remove the `Adyen` and `AdyenCardScanner` pods from your `Podfile` and add `https://github.com/Adyen/adyen-ios` with Swift Package Manager. Pick the products that match the pods you used:

| CocoaPods | Swift Package Manager product |
|---|---|
| `pod 'Adyen'`, `pod 'Adyen/Checkout'` | `AdyenCheckout` |
| `pod 'Adyen/Core'` | `Adyen` |
| `pod 'Adyen/CoreUI'` | `AdyenUI` |
| `pod 'Adyen/Session'` | `AdyenSession` |
| `pod 'Adyen/Card'` | `AdyenCard` |
| `pod 'Adyen/Components'` | `AdyenComponents` |
| `pod 'Adyen/Actions'` | `AdyenActions` |
| `pod 'Adyen/Encryption'` | `AdyenEncryption` |
| `pod 'Adyen/DropIn'` | `AdyenDropIn` |
| `pod 'Adyen/WeChatPay'` | `AdyenWeChatPay` |
| `pod 'Adyen/AdyenTwint'` | `AdyenTwint` |
| `pod 'Adyen/SwiftUI'` | `AdyenSwiftUI` |
| `pod 'Adyen/CardScanner'`, `pod 'AdyenCardScanner'` | `AdyenCardScanner` |

- With CocoaPods, all subspecs are compiled into a single `Adyen` module. With Swift Package Manager, each product is its own module, so import the modules you use (for example `import AdyenCheckout`, `import AdyenUI`, `import AdyenCard`) next to `import Adyen`. See [Imports](README.md#imports).

### Checkout setup

- `CheckoutConfiguration.init` no longer takes `amount:`. The amount comes from the `/sessions` response. Remove the argument.
- Callbacks are passed to `Checkout.setup` as a value instead of being chained on the returned checkout. All handlers are set before setup, and you can't change them on an active checkout.
- The `presentationDelegate:` parameter of `Checkout.setup` is removed, together with the `PresentationDelegate` and `PresentableComponent` protocols. To present actions yourself, use [`onAction(_:)`](#action-presentation).
- The `CheckoutConfiguration` content block supports `if` and `if`/`else`. Before, conditional entries didn't compile. For this, the `CheckoutConfigurationBuilder` methods take and return arrays of configurations, and `buildExpression(_:)` is added. You don't call these methods directly, so your code doesn't change.

#### Session flow

`Checkout.setup(with:configuration:callbacks:)` takes a `CheckoutCallbacks` value. `CheckoutCallbacks(onComplete:onFailure:)` requires both result handlers. `onBeforeSubmit(_:)` and `onAction(_:)` are optional modifiers. Modifiers return a copy, so use the returned value.

##### Before (6.0.0-alpha.1)

```swift
let configuration = try CheckoutConfiguration(
    environment: .test,
    amount: amount,
    clientKey: clientKey
) {
    CardConfiguration()
}

let checkout = try await Checkout.setup(
    with: sessionResponse,
    configuration: configuration,
    presentationDelegate: self
)
.onBeforeSubmit { data in
    .proceed(data: data, sessionData: nil)
}
.onComplete { result in
    // Handle the `SessionCheckoutResult` here.
}
.onFailure { error in
    // Handle the `CheckoutError` here.
}
```

##### After (6.0.0-alpha.2)

```swift
let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey
) {
    CardConfiguration()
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
```

- Session setup returns `Checkout` instead of `SessionCheckout`. `SessionCheckout` is removed.
- `SessionCheckoutResult` is renamed to `CheckoutResult`.
- `CheckoutResult.sessionResult` is optional (`String?`), because the `/sessions/{sessionId}/payments` and `/sessions/{sessionId}/paymentDetails` responses can omit it. Unwrap it before you pass it to the `/sessions/{sessionId}` endpoint.

#### Action-only flow

`Checkout.setup(configuration:callbacks:)` takes an `ActionOnlyCheckoutCallbacks` value. `ActionOnlyCheckoutCallbacks(onAdditionalDetails:onFailure:)` requires both handlers. `onComplete(_:)` and `onAction(_:)` are optional modifiers. Because there is no payment component to present actions on, set `onAction(_:)` in this flow.

`ActionOnlyCheckout.onAdditionalDetails(_:)` and `ActionOnlyCheckout.onComplete(_:)` are removed. Move their closures to `ActionOnlyCheckoutCallbacks`.

##### Before (6.0.0-alpha.1)

```swift
let checkout = try await Checkout.setup(
    configuration: configuration,
    presentationDelegate: self
)
.onAdditionalDetails { data in
    // Send `data` to your server, which makes a /payments/details request.
    // Return the `resultCode` from the response.
    return .completion(resultCode: resultCode)
}
.onComplete { result in
    // Handle the `AdvancedCheckoutResult` here.
}
.onFailure { error in
    // Handle the `CheckoutError` here.
}
```

##### After (6.0.0-alpha.2)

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

`onAdditionalDetails` can't throw, so handle errors from your server call inside it. Return `.completion(resultCode:)` with the `resultCode` of the `/payments/details` response.

#### Checkout types

- `Checkout` is a final class. Session setup returns an instance of it, and the static methods `Checkout.setup(...)` and `Checkout.handleReturn(url:)` keep their names. Replace `PaymentCheckout` type annotations with `Checkout`.
- `ActionOnlyCheckout` remains a separate final class. It handles actions and doesn't create payment components or Drop-in.
- `BaseCheckout` is removed. `Checkout` and `ActionOnlyCheckout` no longer share a public superclass, so update helpers, extensions and stored properties that used it. Both classes keep `handle(action:)`.

#### Advanced flow

The advanced flow is not available in this release. Use the session flow for payment components and Drop-in, or the action-only flow if your server makes the `/payments` call. The following API is no longer public:

- `Checkout.setup(with: PaymentMethods, configuration:presentationDelegate:)` and `AdvancedCheckout`
- `SubmitResult`, `PaymentComponentData`, `PartialPayment`, `PartialPaymentOrder` and `BrowserInfo`

`AdvancedCheckoutResult` remains public, because the action-only flow passes it to `onComplete`. In the session flow, inspect or change shopper data with `CheckoutCallbacks.onBeforeSubmit(_:)`, which receives `BeforeSubmitData`.

#### Callback closures

- The handler typealiases `SubmitHandler`, `AdditionalDetailsHandler` and `BeforeSubmitHandler` are no longer public. Public callback methods declare the closure type inline. If your code names one of these typealiases, replace it with the closure type.
- `CheckoutCallbacks`, `ActionOnlyCheckoutCallbacks`, `CardCallbacks`, `AddressCallbacks` and `ApplePayCallbacks` conform to `Sendable`, and `CheckoutAdditionalCallbacks` refines `Sendable`. Every closure you pass to these types is `@MainActor @Sendable` and runs on the main actor. With strict concurrency checking enabled, a closure can't mutate captured local variables or capture non-`Sendable` values. Capture main-actor-isolated objects, such as view models, instead.

#### Additional callbacks

Callbacks that belong to a payment method are passed in the trailing additional callbacks block of `CheckoutCallbacks`:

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
        .onBinChange { binValue in
            // Handle the new BIN here.
        }
}
```

The block is optional and supports conditional entries. When a callback type appears more than once, the last value replaces the earlier ones. Additional callbacks apply to standalone components and to components created inside Drop-in. `ActionOnlyCheckoutCallbacks` doesn't take an additional callbacks block. See [Card callbacks](#card-callbacks), [Address lookup callbacks](#address-lookup-callbacks) and [Apple Pay callbacks](#apple-pay-callbacks).

### Action presentation

`CheckoutCallbacks` and `ActionOnlyCheckoutCallbacks` have an optional `onAction(_:)` modifier. It is called once the SDK has built the view controller for an action, and receives the action's `ActionData` and that `UIViewController`, so you decide how the action is presented:

```swift
.onAction { [weak self] actionData, actionViewController in
    // Use `actionData.type` to check which action is shown.
    self?.present(actionViewController, animated: true)
}
```

- `ActionData.type` is an `ActionType`, a `RawRepresentable` struct with the known values `redirect`, `nativeRedirect`, `threeDS2`, `sdk`, `qrCode`, `await` and `voucher`. It is a struct rather than an enum, so new action types don't break `switch` statements in your code. Always handle unknown values. BACS Direct Debit mandates are `voucher` actions.
- When no handler is set, the SDK presents the view controller on the payment component that started the flow.
- `onAction(_:)` is only called when an action has a view controller for you to present. It isn't called when the SDK handles the action itself. For example, the SDK presents the 3D Secure 2 challenge itself, so the challenge doesn't call `onAction(_:)`.
- Drop-in presents actions in its own navigation stack, so `onAction(_:)` is not called for actions inside Drop-in.

### Payment methods

You select a payment method by passing one of the payment methods of the checkout, instead of a `PaymentMethodType` or the identifier of a stored payment method:

- `Checkout.paymentMethods` returns a `PaymentMethods` value instead of an optional. Its `regular` and `stored` arrays are in the order of the `/sessions` response. Missing payment method data is an empty array.
- `createPaymentComponent(for:)` takes `any PaymentMethod` from `checkout.paymentMethods`. `createPaymentComponent(for: PaymentMethodType)` and `createPaymentComponent(for: String)` are removed.
- The new `isPaymentMethodAvailable(for:)` checks whether a payment method can be used before you create its component.

##### Before (6.0.0-alpha.1)

```swift
let cardComponent = try checkout.createPaymentComponent(for: .scheme)

if let storedPaymentMethod = checkout.paymentMethods?.stored.first {
    let storedComponent = try checkout.createPaymentComponent(for: storedPaymentMethod.identifier)
}
```

##### After (6.0.0-alpha.2)

```swift
if let card = checkout.paymentMethods.regular.first(where: { $0.type == .scheme }),
   checkout.isPaymentMethodAvailable(for: card) {
    let cardComponent = try checkout.createPaymentComponent(for: card)
}

if let storedPaymentMethod = checkout.paymentMethods.stored.first {
    let storedComponent = try checkout.createPaymentComponent(for: storedPaymentMethod)
}
```

`isPaymentMethodAvailable(for:)` never throws. It returns `false` when the payment method isn't in the checkout's payment methods, when the SDK doesn't support it, or when the device or configuration doesn't meet its requirements, for example Apple Pay on a device that can't make Apple Pay payments. Drop-in uses the same check to hide unavailable payment methods.

#### Payment method types

`AdyenCheckout` has new public types that describe the payment methods of a checkout:

- `PaymentMethod` is a protocol with `id`, `type` and `name`. `RegularPaymentMethod` and `StoredPaymentMethod` refine it. All three refine `Sendable`.
- `PaymentMethods` holds `regular: [any RegularPaymentMethod]` and `stored: [any StoredPaymentMethod]`.
- `CardPaymentMethod` is a regular payment method with `brands` and `fundingSource`. Regular Bancontact cards are also `CardPaymentMethod`. Check `type` (`.scheme` or `.bcmc`) to tell them apart.
- `StoredCardPaymentMethod` is a stored payment method with `brand`, `lastFour`, `expiryMonth` and `expiryYear`. Stored Bancontact cards are `StoredCardPaymentMethod` with `brand` set to `.bcmc`.
- Other payment methods are only exposed as `any RegularPaymentMethod` or `any StoredPaymentMethod`.
- These types have no public initializers and don't conform to `Codable`.

To read card details, cast to `CardPaymentMethod` or `StoredCardPaymentMethod`. For example, when the `/sessions` response lists debit and credit cards separately, select a card by its funding source:

```swift
let debitCard = checkout.paymentMethods.regular
    .compactMap { $0 as? CardPaymentMethod }
    .first { $0.fundingSource == .debit }

if let debitCard, checkout.isPaymentMethodAvailable(for: debitCard) {
    let component = try checkout.createPaymentComponent(for: debitCard)
}
```

#### Payment method identifiers

- Only pass payment methods taken from the same `Checkout`. The `id` of a regular payment method is generated for each `Checkout`, so don't store it. The `id` of a stored payment method is its stored payment method identifier.
- When the `id` isn't in the checkout's payment methods, `isPaymentMethodAvailable(for:)` returns `false`, and `createPaymentComponent(for:)` throws a `CheckoutError` with the `.paymentMethodFailure` code.

#### Payment method models

- The payment method models of the `Adyen` module are no longer public, for example the previous `PaymentMethods`, `PaymentMethod`, `StoredPaymentMethod`, `CardPaymentMethod`, `StoredCardPaymentMethod`, `GenericPaymentMethod` and `StoredGenericPaymentMethod`. Some of their names are reused by the new types in `AdyenCheckout`, which have different properties. For example, use `id` instead of `identifier`.
- `PaymentMethodType`, `CardBrand`, `CardFundingSource`, `Issuer` and `PhoneExtension` remain public.
- The typealiases `DokuWalletPaymentMethod`, `AlfamartPaymentMethod`, `IndomaretPaymentMethod` and `SevenElevenPaymentMethod` are removed.

### Payment components

- `CheckoutPaymentComponent.viewController` is no longer optional. Remove `guard let` and `if let` unwrapping.
- `CheckoutConfiguration.showsSubmitButton(_:)` only applies to components created with `createPaymentComponent(for:)`. Drop-in ignores it and always shows the submit buttons of the components it presents.
- `FinalizableComponent` and `Component.finalizeIfNeeded(with:completion:)` are no longer public. Checkout ends the payment in the component and then calls `onComplete` or `onFailure`.

### Drop-in

Drop-in is available. Add `DropInConfiguration` to `CheckoutConfiguration`, set up checkout and create Drop-in with `createDropIn()`:

```swift
let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey
) {
    DropInConfiguration()
        .hideStoredPaymentMethods(false)
        .startWithLastStoredPaymentMethod(true)

    CardConfiguration()
}

let checkout = try await Checkout.setup(
    with: sessionResponse,
    configuration: configuration,
    callbacks: callbacks
)

let dropIn = try checkout.createDropIn()
present(dropIn.viewController, animated: true)
```

- Keep references to the checkout and to the `CheckoutDropInComponent` while Drop-in is shown. Each `createDropIn()` call returns a new component.
- `createDropIn()` throws a `CheckoutError` with the `.paymentMethodFailure` code when none of the payment methods can be shown.
- `CheckoutDropInComponent` only exposes its `viewController`.
- `hideStoredPaymentMethods(_:)` only affects the payment method list. It is independent of `startWithLastStoredPaymentMethod(_:)`, so Drop-in can start with a stored payment method while the list hides the stored section.
- Drop-in skips the payment method list when there is exactly one regular payment method it can show and no stored payment methods.
- Shoppers can remove stored payment methods in Drop-in when the `/sessions` response allows it.
- When the shopper closes Drop-in, for example with the Cancel button of the payment method list or the preselected payment method screen, or by closing the web page of a redirect, Drop-in dismisses itself and then calls `onFailure` with a `CheckoutError` with the `.cancelled` code. Drop-in is already dismissed when `onFailure` runs, so you can present your own UI from it. After a payment result or another failure, dismiss Drop-in yourself in `onComplete` or `onFailure`.
- Closing a voucher in Drop-in with the Cancel button calls `onComplete`. `CheckoutResult.resultCode` holds the result code of the `/payments` response that returned the voucher, typically `presentToShopper`. BACS Direct Debit mandates behave the same way, because they are shown as vouchers.

See the [Drop-in guide](guides/v6/drop-in.md).

### Internal types

- `AdyenContext`, `AdyenContextAware` and `Component` are no longer public. Components are created through `Checkout` and can't be constructed or subclassed directly, so integrations don't need these types.

### Payment and action details

- `OpaqueEncodable` and `AnyEncodable` are removed. Encode `ActionComponentData.details` directly instead of its `encodable` property:

```swift
// Before
try container.encode(data.details.encodable, forKey: .details)

// After
try container.encode(data.details, forKey: .details)
```

- The payment method details types are no longer public. The SDK builds the `/payments` request from them, so integrations don't use them: `CardDetails`, `StoredPaymentDetails`, `GenericPaymentDetails`, `ACHDirectDebitDetails`, `AffirmDetails`, `ApplePayDetails`, `AtomeDetails`, `BACSDirectDebitDetails`, `BasicPersonalInfoFormDetails`, `BLIKDetails`, `BoletoDetails`, `CashAppPayDetails`, `DokuDetails`, `GiftCardDetails`, `IssuerListDetails`, `MBWayDetails`, `MealVoucherDetails`, `OnlineBankingDetails`, `PayToDetails`, `QiwiWalletDetails`, `SEPADirectDebitDetails`, `TwintDetails` and `UPIComponentDetails`, and the `IssuerListDetails` aliases `MOLPayDetails`, `DotpayDetails`, `EPSDetails`, `EntercashDetails`, `OpenBankingDetails` and `OnlineBankingPolandDetails`.
- `Details`, `PaymentMethodDetails` and `PartialPaymentMethodDetails` are no longer public. `AdditionalDetails` is the only details protocol left, and it refines `Encodable` directly.
- `RedirectDetails`, `AwaitActionDetails` and `KCPDetails` are no longer public. `ActionComponentData.details` provides them as `AdditionalDetails`. Encode it as shown above without checking its concrete type.
- `AdditionalDetails` refines `Sendable`, and `ActionComponentData` is `Sendable`, so you can pass them across concurrency domains, for example from `onAdditionalDetails` to a background networking task.

### Actions

- `Action` is a struct instead of an enum, so Adyen can add action types without breaking your code. Decode it from the `action` object of the `/payments` response and pass it to `handle(action:)` as before. You can no longer switch over its cases. To check what kind of action it is, use its `type` property.
- The types that describe each kind of action are no longer public: `RedirectAction`, `ThreeDS2Action`, `ThreeDS2FingerprintAction`, `ThreeDS2ChallengeAction`, `SDKAction`, `WeChatPaySDKAction`, `WeChatPaySDKData`, `TwintSDKAction`, `TwintSDKData`, `AwaitAction`, `RedirectableAwaitAction`, `QRCodeAction`, `DocumentAction`, `VoucherAction`, `AnyVoucherAction`, `GenericVoucherAction`, `BoletoVoucherAction`, `DokuVoucherAction`, `EContextStoresVoucherAction`, `EContextATMVoucherAction`, `OXXOVoucherAction` and `MultibancoVoucherAction`.
- `AwaitPaymentMethod`, `QRCodePaymentMethod`, `VoucherPaymentMethod` and `DocumentPaymentMethod` are removed. Use the matching `PaymentMethodType` static properties instead. Most property names stay the same. These differ:

| Before | After |
|---|---|
| `AwaitPaymentMethod.mbway` | `PaymentMethodType.mbWay` |
| `AwaitPaymentMethod.upicollect` | `PaymentMethodType.upiCollect` |
| `VoucherPaymentMethod.boletoBancairoSantander` | `PaymentMethodType.boletoBancarioSantander` |
| `DocumentPaymentMethod.bacs` | `PaymentMethodType.bacsDirectDebit` |
| `QRCodePaymentMethod.upiQRCode` | `PaymentMethodType.upiQR` |

- Await actions are decoded for any payment method. Before, an await action for a payment method that was not listed in `AwaitPaymentMethod` failed to decode.

### Await action screen

- The await action screen shows the same texts for every payment method. Override them with `CheckoutLocalizationKey.awaitTitle`, `.awaitDescription` and `.awaitStatus` in your `CheckoutLocalizationProvider`, or with the `adyen_checkout_await_title`, `adyen_checkout_await_description` and `adyen_checkout_await_status` keys in your strings file.
- `CheckoutLocalizationKey.awaitLoading` is removed. Use `CheckoutLocalizationKey.awaitStatus` instead.
- The previous await texts are removed, together with their `LocalizationKey` constants:
  - `adyen.await.waitForConfirmation` (`awaitWaitForConfirmation`)
  - `adyen.mbway.confirmPayment` (`mbwayConfirmPayment`)
  - `adyen.blik.confirmPayment` (`blikConfirmPayment`)
  - `adyen.upi.collect.confirmPayment` (`upiCollectConfirmPayment`)
  - `adyen.upi.vpaWaitingMessage` (`upiVpaWaitingMessage`)
  - `adyen.payto.await.description` (`paytoAwaitDescription`)

### Payment method type

- `PaymentMethodType` is a struct instead of an enum, so Adyen can add payment method types without breaking your code. Known types are static properties, for example `PaymentMethodType.scheme`. A `switch` over a `PaymentMethodType` needs a `default` case.
- `PaymentMethodType.other(_:)` is removed. Use `PaymentMethodType(_:)` instead, for example `PaymentMethodType("ideal")`. It keeps any `txVariant`, including types the SDK doesn't know. `PaymentMethodType(rawValue:)` does the same.
- `PaymentMethodType(rawValue:)` no longer returns an optional.
- A `PaymentMethodType` can be created from a string literal, so `paymentMethod.type == "ideal"` and `case "ideal":` in a `switch` compile.
- New properties are added for types returned in actions: `pix`, `promptPay`, `duitNow` and `payNow`.
- `PaymentMethodType.boleto` is removed. Use `PaymentMethodType.boletoBancarioSantander` instead.
- `PaymentMethodType.card` is removed. Cards use `PaymentMethodType.scheme`. A payment method with type `card` is no longer handled as a card payment method.
- Some properties are renamed:

| Before | After |
|---|---|
| `PaymentMethodType.giftcard` | `PaymentMethodType.giftCard` |
| `PaymentMethodType.onlineBankingPoland` | `PaymentMethodType.onlineBankingPL` |
| `PaymentMethodType.upiQr` | `PaymentMethodType.upiQR` |

- The SDK doesn't support the following payment method types and leaves them out of the payment methods list, so they are no longer public: `bcmcMobileQR`, `weChatMiniProgram`, `weChatQR`, `weChatPayWeb`, `googlePay`, `afterpay`, `androidPay` and `amazonPay`. To check for one of them, compare the raw value, for example `type.rawValue == "wechatpayQR"`.

### Result codes

- `CheckoutResultCode` is a struct instead of an enum, so Adyen can add result codes without breaking your code. Known result codes are static properties, for example `CheckoutResultCode.authorised`. A `switch` over a `CheckoutResultCode` needs a `default` case.
- `CheckoutResultCode.other(_:)` is removed. Use `CheckoutResultCode(rawValue:)` instead, or compare `rawValue`.
- `CheckoutResultCode` conforms to `Hashable` and `Sendable`.

### Card brands

- `CardBrand` is a struct instead of an enum, so Adyen can add card brands without breaking your code. Known brands are static properties, for example `CardBrand.visa`. A `switch` over a `CardBrand` needs a `default` case.
- `CardBrand.other(named:)` is removed. Use `CardBrand(rawValue:)` instead, for example `CardBrand(rawValue: "eftpos_australia")`.
- A `CardBrand` created from the raw value of a known brand is equal to the static property, for example `CardBrand(rawValue: "visa") == .visa`.
- `CardBrand` conforms to `Sendable`.

### Card funding source

- `CardFundingSource` is a struct instead of an enum, so Adyen can add funding sources without breaking your code. Known funding sources are static properties: `CardFundingSource.debit` and `CardFundingSource.credit`. A `switch` over a `CardFundingSource` needs a `default` case.
- `CardFundingSource(rawValue:)` no longer returns an optional.
- A card payment method with a funding source the SDK doesn't know no longer fails to decode. Its `fundingSource` keeps the raw value.
- `CardFundingSource` conforms to `Sendable`.

### Card component

- The card scanner is bundled with `AdyenCard`. The new `CardConfiguration.showCardScanner(_:)` (default `true`) controls whether the scan button is shown in the card number field. The button is shown on devices with a camera. Add `NSCameraUsageDescription` to your app's `Info.plist`, because the scanner uses the camera. Without it, opening the scanner stops with an assertion failure in debug builds. In release builds, iOS terminates the app when the scanner requests camera access. To hide the button, use `showCardScanner(false)`. See [Card scanner](guides/v6/card.md#card-scanner).
- `CardScannerError` is no longer public. The completion of `CardScanner.createCardScanner(localizationBundle:completion:)` receives a `Result<CardScanDetails, Error>` instead of a `Result<CardScanDetails, CardScannerError>`. Remove code that reads `kind` from the error. The scanner only reports successful scans, as before.
- `CheckoutError.Code.cardScannerFailure` is new. It identifies a card scanner failure. The SDK doesn't report it in this release.
- The `supportedCountryCodes` parameter of `BillingAddressMode.full(supportedCountryCodes:hideForCardBrands:)` is a `Set<String>` instead of `[String]`. Array literals still compile.
- `hideForCardBrands` hides the billing address only for the brand the shopper selected, once the BIN lookup confirms it. Before, a brand guessed from the first digits hid the billing address, and on dual-brand cards the selected brand was ignored.

#### Card callbacks

`CardConfiguration.onBinChange(_:)` and `CardConfiguration.onBinLookup(_:)` are removed. Use the same closures on `CardCallbacks` in the [additional callbacks block](#additional-callbacks) of `CheckoutCallbacks`:

##### Before (6.0.0-alpha.1)

```swift
CardConfiguration()
    .onBinChange { binValue in
        // Handle the new BIN here.
    }
    .onBinLookup { data in
        // Handle the BIN lookup result here.
    }
```

##### After (6.0.0-alpha.2)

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
        .onBinChange { binValue in
            // Handle the new BIN here.
        }
        .onBinLookup { data in
            // Handle the BIN lookup result here.
        }
}
```

`onBinChange` receives the first 6 digits of the card number and is called only when that value changes, so it is not called for digits 7 to 15. It receives the first 8 digits once the card number is valid and has at least 16 digits, goes back to 6 digits if the number is no longer valid, and receives an empty string when the field is cleared.

#### Address lookup callbacks

`BillingAddressMode.lookup` only takes `hideForCardBrands`. Move its `onAddressLookup` closure to `AddressCallbacks(onAddressLookup:)`, and its optional `onAddressSelected` closure to the `AddressCallbacks.onAddressSelected(_:)` modifier. Put `AddressCallbacks` in the [additional callbacks block](#additional-callbacks), and keep `CardConfiguration().billingAddressMode(.lookup())` for the UI.

- The lookup closure receives a search term and returns `[AddressLookupResult]`.
- The selection closure receives the selected result and returns a `PostalAddress`, or throws. Without a selection closure, the result's postal address is used as is.
- Both closures are `@MainActor @Sendable` and start on the main actor. Await your address service instead of doing slow synchronous work in them.
- When a card configuration uses `.lookup()` and `CheckoutCallbacks` has no `AddressCallbacks`, `Checkout.setup` throws a `CheckoutError` with the `.invalidConfiguration` code before it makes any network request.

See [Address lookup callbacks](guides/v6/card.md#address-lookup-callbacks).

#### Installments configuration

The installments API is aligned across the Adyen SDKs. `InstallmentOptions` takes `values` and a list of `plans` instead of `monthValues` and an `includesRevolving` flag, and has an optional `preselectedValue`.

##### Before (6.0.0-alpha.1)

```swift
CardConfiguration()
    .installmentConfiguration(
        InstallmentConfiguration(
            cardBasedOptions: [.visa: InstallmentOptions(maxInstallmentMonth: 8, includesRevolving: true)],
            defaultOptions: InstallmentOptions(monthValues: [2, 3], includesRevolving: false)
        )
    )
```

##### After (6.0.0-alpha.2)

```swift
CardConfiguration()
    .installmentConfiguration(
        InstallmentConfiguration(
            defaultOptions: InstallmentOptions(values: [2, 3]),
            cardBasedOptions: [.visa: InstallmentOptions(maxInstallments: 8, plans: [.regular, .revolving])]
        )
    )
```

- `monthValues` is renamed to `values`, and the values are `Int` instead of `UInt`.
- `maxInstallmentMonth` is renamed to `maxInstallments`.
- `includesRevolving: Bool` is replaced by `plans: [InstallmentOptions.Plan]`, which defaults to `[.regular]`.
- The new optional `preselectedValue` sets the number of installments selected when the card form opens.
- The `regularInstallmentMonths` property is renamed to `values`, and the `includesRevolving` property is replaced by `plans`.
- The `InstallmentConfiguration` initializer parameters are reordered to `(defaultOptions:cardBasedOptions:showInstallmentAmount:)`, and `cardBasedOptions` is optional.
- Installments are no longer shown for card payment methods with a `debit` funding source.

In the session flow, installments come from the `/sessions` response. See [Card component: session flow](guides/v6/card-session-flow.md).

### Apple Pay

#### Apple Pay callbacks

The `onAuthorize(_:)`, `onSelectShippingContact(_:)`, `onSelectShippingMethod(_:)` and `onChangeCouponCode(_:)` modifiers moved from `ApplePayConfiguration` to `ApplePayCallbacks`. `ApplePayConfiguration.onPaymentMethodChange(_:)` moved to `ApplePayCallbacks` too and is renamed to `onSelectPaymentMethod(_:)`. The closures are now `@MainActor @Sendable`. Their parameters and return types are unchanged. Put `ApplePayCallbacks` in the [additional callbacks block](#additional-callbacks), and keep only configuration in `ApplePayConfiguration`.

##### Before (6.0.0-alpha.1)

```swift
let configuration = try CheckoutConfiguration(environment: .test, amount: amount, clientKey: clientKey) {
    try ApplePayConfiguration(paymentRequest: paymentRequest)
        .onAuthorize { payment in
            PKPaymentAuthorizationResult(status: .success, errors: nil)
        }
        .onSelectShippingMethod { shippingMethod, summaryItems in
            PKPaymentRequestShippingMethodUpdate(paymentSummaryItems: summaryItems)
        }
}
```

##### After (6.0.0-alpha.2)

```swift
let configuration = try CheckoutConfiguration(environment: .test, clientKey: clientKey) {
    try ApplePayConfiguration(paymentRequest: paymentRequest)
}

let callbacks = CheckoutCallbacks(
    onComplete: { result in
        // Handle the `CheckoutResult` here.
    },
    onFailure: { error in
        // Handle the `CheckoutError` here.
    }
) {
    ApplePayCallbacks()
        .onAuthorize { payment in
            PKPaymentAuthorizationResult(status: .success, errors: nil)
        }
        .onSelectShippingMethod { shippingMethod, summaryItems in
            PKPaymentRequestShippingMethodUpdate(paymentSummaryItems: summaryItems)
        }
}
```

#### Apple Pay button

The Apple Pay component shows the Apple Pay button itself:

- `viewController` is a screen that only contains the Apple Pay button. Presenting it no longer opens the Apple Pay sheet. When `showsSubmitButton(false)` is set on `CheckoutConfiguration`, the screen is empty.
- To use your own Apple Pay button, call `submit()` on the component when the shopper taps it. This opens the Apple Pay sheet.
- The component can be reused after the shopper cancels the sheet or a payment fails.
- Drop-in shows the Apple Pay button above the payment methods list, also when `showsSubmitButton(false)` is set.
- Set the button's type, style and corner radius with the new `ApplePayConfiguration.buttonAppearance(_:)`. Without a corner radius, the button keeps the system's default corner radius:

```swift
try ApplePayConfiguration(paymentRequest: paymentRequest)
    .buttonAppearance(ApplePayButtonAppearance(buttonType: .buy, buttonStyle: .black, cornerRadius: 8))
```

#### Apple Pay errors

- An invalid payment request no longer makes creating the component fail. When the sheet can't be opened, `onFailure` receives a `CheckoutError` with the `.invalidConfiguration` code.
- `ApplePayComponent.Error` is no longer public. Apple Pay errors are reported as `CheckoutError`: `.invalidConfiguration` for an invalid configuration or payment request, and `.paymentMethodFailure` when the device or wallet can't make the payment. `message` describes the specific problem.
- `ApplePayConfiguration(paymentRequest:)` throws a `CheckoutError` with the `.invalidConfiguration` code when the payment request is invalid, for example when `merchantIdentifier` is empty or the grand total is negative.
- `onComplete` and `onFailure` are called after the Apple Pay sheet has shown the result and is dismissed.
- When `onSelectShippingContact`, `onSelectShippingMethod`, `onChangeCouponCode` or `onSelectPaymentMethod` returns invalid summary items, the Apple Pay sheet closes and `onFailure` is called once with a `CheckoutError` with the `.invalidConfiguration` code. The shopper can't continue paying with the previous items.

See the [Apple Pay guide](guides/v6/apple-pay.md).

### Issuer list component

Selecting an issuer in an issuer list, such as EPS or Online Banking Poland, no longer starts the payment right away. The shopper selects an issuer and confirms with the Continue button:

- The payment starts when the shopper taps Continue. Without a selection, the component shows an error.
- To use your own submit button, set `showsSubmitButton(false)` on `CheckoutConfiguration` and call `submit()` on the component when the shopper taps it. The Continue button is hidden, so the payment only starts when you call `submit()`.
- The title and the search bar are navigation bar items. To show them, embed the component's `viewController` in a `UINavigationController`.
- Drop-in always shows the Continue button.
- Override the description above the list and the error shown without a selection with `CheckoutLocalizationKey.issuerListDescription` and `.issuerListErrorNoSelection` in your `CheckoutLocalizationProvider`.

### ACH Direct Debit component

- The new `ACHDirectDebitConfiguration` configures the ACH Direct Debit component, with `shopperInformation(_:)`, `showStorePaymentMethod(_:)`, `showBillingAddress(_:)` and `billingAddressCountryCodes(_:)`. Add it to `CheckoutConfiguration`. See [ACH Direct Debit](guides/v6/payment-methods.md#ach-direct-debit).

### BACS Direct Debit component

The component has a single screen:

- The shopper pays directly from the form. The confirmation screen is removed.
- To use your own submit button, set `showsSubmitButton(false)` on `CheckoutConfiguration` and call `submit()` on the component when the shopper taps it.
- Create the component with the payment method whose `type` is `.bacsDirectDebit`.

### Twint

- The new `TwintActionConfiguration(callbackAppScheme:)` configures the Twint app switch. Add it to `CheckoutConfiguration` to handle Twint actions, and set `maxIssuerNumber(_:)` to the highest issuer scheme your app lists. See [Twint](guides/v6/payment-methods.md#twint).

### Colors

- `UIColor.Adyen` is no longer public. Customize colors through `CheckoutTheme` and `CheckoutColors` instead, and pass the theme with `CheckoutConfiguration.theme(_:)`.

### Theme

- `CheckoutTheme.cornerRadius(_:)` is no longer public. The SDK uses its default corner radius. Remove the call.
- `AdyenFonts` and `FontSize` are no longer public. Fonts are not configurable.

### Store payment method strings

- The card store payment method toggle now reads "Remember my card details for future payments" in English. Its localization key was renamed from `adyen.card.storeDetailsButton` to `adyen_checkout_card_store_details_label`, and `CheckoutLocalizationKey.cardStorePaymentMethod` was renamed to `CheckoutLocalizationKey.cardStoreDetailsLabel`. If you override this string in your own strings table or through a `CheckoutLocalizationProvider`, rename your overrides to keep the custom text.
- ACH Direct Debit and Cash App Pay no longer use the card store details key for their store payment method toggle. They use the new `adyen_checkout_store_details_label` key (`CheckoutLocalizationKey.storeDetailsLabel`). If you override this string in your own strings table, add the new key to keep the custom text for these components.
- `CheckoutLocalizationKey.cardStoreDetailsLabel` now only changes the card toggle.

### Card security code strings

- The security code field shows a hint below the field and specific error messages for an empty or incomplete code. `CheckoutLocalizationKey.cardSecurityCodeHint3Digits` and `.cardSecurityCodeHint4Digits` are renamed to `.cardSecurityCodeHintThreeDigits` and `.cardSecurityCodeHintFourDigits`.
- `CheckoutLocalizationKey.cardSecurityCodeInvalid` and the `adyen.card.cvcItem.invalid` key are removed. Use the new error keys instead:

| `CheckoutLocalizationKey` | Strings file key | English text |
|---|---|---|
| `cardSecurityCodeErrorEmptyThreeDigits` | `adyen_checkout_card_security_code_error_empty_three_digits` | Enter the security code. 3 digits on back of card |
| `cardSecurityCodeErrorEmptyFourDigits` | `adyen_checkout_card_security_code_error_empty_four_digits` | Enter the security code. 4 digits on front of card |
| `cardSecurityCodeErrorIncompleteThreeDigits` | `adyen_checkout_card_security_code_error_incomplete_three_digits` | Enter a valid security code. 3 digits on back of card |
| `cardSecurityCodeErrorIncompleteFourDigits` | `adyen_checkout_card_security_code_error_incomplete_four_digits` | Enter a valid security code. 4 digits on front of card |

### Card expiry date hint

- The card expiry date field now shows a hint below the field that reads "Front of card in MM/YY format" in English. Its localization key was renamed from `adyen.card.expiryItem.placeholder` to `adyen_checkout_card_expiry_date_hint`. If you override this string in your own strings table, rename your override to keep the custom text. Overrides through `CheckoutLocalizationKey.cardExpiryDateHint` keep working.

### Card field visibility

- `CardConfiguration.FieldVisibility` is renamed to `CheckoutFieldVisibility` and is declared in the `Adyen` module. Its cases are unchanged. If your code names the type, rename it and add `import Adyen`. Calls such as `.koreanAuthenticationVisibility(.auto)` need no change.

### Renamed localization keys

- Some `CheckoutLocalizationKey` members are renamed to match the Android SDK. Rename them in your `CheckoutLocalizationProvider`:

| Before | After |
|---|---|
| `cardSecurityCode` | `cardSecurityCodeLabel` |
| `dropInManageFavoritesTitle` | `dropinStoredPaymentMethodManagementTitle` |
| `dropInManageFavoritesCardsSectionTitle` | `dropinStoredPaymentMethodManagementCardsSectionTitle` |
| `dropInManageFavoritesOthersSectionTitle` | `dropinStoredPaymentMethodManagementOthersSectionTitle` |
| `dropInManageFavoritesRemove` | `dropinStoredPaymentMethodManagementRemoveLabel` |
| `dropInManageFavoritesRemoveConfirmation` | `dropinStoredPaymentMethodManagementRemoveConfirmationLabel` |
| `dropInOtherPaymentMethods` | `dropinPreselectedPaymentMethodOtherPaymentMethodsButtonLabel` |
| `dropInPaymentMethodListFavoritesSectionAction` | `dropinPaymentMethodListFavoritesSectionActionLabel` |
| `dropInPaymentMethodListFavoritesSectionTitle` | `dropinPaymentMethodListFavoritesSectionTitle` |
| `dropInPaymentMethodListOptionsTitleWithFavorites` | `dropinPaymentMethodListPaymentOptionsSectionTitleWithFavorites` |

- Apart from `cardSecurityCodeLabel`, these members now take effect. Before, the SDK didn't request them, so a value returned for them had no effect.
- The button that shows all payment methods on the preselected payment method screen uses the `adyen_checkout_dropin_preselected_payment_method_other_payment_methods_button_label` key instead of `adyen.preselectedPaymentMethod.otherOptions`. If you override this string in your own strings table, rename your override to keep the custom text.
- The description on the card brand selector uses the `adyen_checkout_card_dual_brand_selector_description` key instead of `adyen.creditCard.dualBrand.description`. If you override this string in your own strings table, rename your override to keep the custom text.

### New localization keys

New `CheckoutLocalizationKey` members cover the installments picker (`cardInstallments...`), the country picker (`countryPickerTitle`, `countryPickerDescription`), the Drop-in screens (`dropin...`), the pay button for a zero amount (`payButtonLabelZeroAmount`) and the store details toggle of other components (`storeDetailsLabel`). For the full list, see the [localization guide](guides/v6/localization.md).

### Removed localization keys

- `CheckoutLocalizationKey.cardNumberInvalidUnsupportedBrand`, `CheckoutLocalizationKey.cardDualBrandSelectorTitle` and `CheckoutLocalizationKey.dropInPaymentMethodListDescription` are removed. The SDK did not request these strings, so a value returned for them from a `CheckoutLocalizationProvider` had no effect.
- The following `CheckoutLocalizationKey` members are removed for the same reason: `generalBack`, `generalClose`, `cardExpiryDateInvalidTooOld`, `cardExpiryDateInvalidTooFarInTheFuture`, `cardSocialSecurityNumber`, `cardSocialSecurityNumberInvalid`, `dropInPaymentMethodListOptionsSectionTitle`, `dropInPaymentMethodCardDescription`, `mbwayCountryCode`, `mbwayInvalidPhoneNumber`, `mbwayPhoneNumber` and `blikCodeHint`.
- The following localization keys are no longer used by the SDK and are removed from the SDK strings in every language, together with their `LocalizationKey` constants. Overrides for them in your own strings table have no effect and can be deleted:
  - `adyen.paymentMethod.removeButton` (`paymentMethodRemoveButton`)
  - `adyen.sepa.consentLabel` (`sepaConsentLabel`)
  - `adyen.card.cvcItem.title` (`cardCvcItemTitle`), replaced by `adyen_checkout_card_security_code_label`
  - `adyen.card.cvcItem.placeholder.digits` (`cardCvcItemPlaceholderDigits`)
  - `adyen.card.securityCode.title` (`cardSecurityCodeTitle`)
  - `adyen.card.securityCode.description` (`cardSecurityCodeDescription`)
  - `adyen.card.stored.title` (`cardStoredTitle`)
  - `adyen.card.stored.message` (`cardStoredMessage`)
  - `adyen.card.stored.expires` (`cardStoredExpires`)
  - `adyen.card.numberItem.unsupportedBrand` (`cardNumberItemUnsupportedBrand`)
  - `adyen.creditCard.dualBrand.title` (`creditCardDualBrandTitle`)
  - `adyen.card.taxNumber.label` (`cardTaxNumberLabel`)
  - `adyen.card.installments.numberOfInstallments` (`cardInstallmentsNumberOfInstallments`)
  - `adyen.card.installments.monthsAndPrice` (`cardInstallmentsMonthsAndPrice`)
  - `adyen.card.installments.months` (`cardInstallmentsMonths`)
  - `adyen.card.installments.plan` (`cardInstallmentsPlan`)
  - `adyen.card.installments.oneTime`, replaced by `adyen_checkout_card_installments_one_time_label`
  - `adyen.card.installments.title`, replaced by `adyen_checkout_card_installments_title`
  - `adyen.card.installments.revolving`, replaced by `adyen_checkout_card_installments_revolving_label`
  - `adyen.dropIn.stored.title` (`dropInStoredTitle`)
  - `adyen.dropIn.preselected.openAll.title` (`dropInPreselectedOpenAllTitle`)
  - `adyen.preselectedPaymentMethod.subtitle` (`preselectedPaymentMethodSubtitle`)
  - `adyen.applePay.total` (`applePayTotal`)
  - `adyen.preauthorizeWith` (`preauthorizeWith`)
  - `adyen.confirmPreauthorization` (`confirmPreauthorization`)
  - `adyen.voucher.finish` (`voucherFinish`)
  - `adyen.amount` (`amount`)
  - `adyen.countryField.title` (`countryFieldTitle`)
  - `adyen.stateField.placeholder` (`stateFieldPlaceholder`)
  - `adyen.stateOrProvinceField.title` (`stateOrProvinceFieldTitle`)
  - `adyen.stateOrProvinceField.placeholder` (`stateOrProvinceFieldPlaceholder`)
  - `adyen.errorFeedback.emptyField` (`errorFeedbackEmptyField`)
  - `adyen.errorFeedback.incorrectFormat` (`errorFeedbackIncorrectFormat`)
  - `adyen.boleto.personalDetails` (`boletoPersonalDetails`)
  - `adyen.giftcard.remove.title` (`giftcardRemoveTitle`)
  - `adyen.giftcard.remove.message` (`giftcardRemoveMessage`)
  - `adyen.giftcard.paymentMethod.title` (`giftcardPaymentMethodTitle`)
  - `adyen.partialPayment.payRemainingAmount` (`partialPaymentPayRemainingAmount`)
  - `adyen.cashAppPay.title` (`cashAppPayTitle`)
  - `adyen.threeds2.DA.opticID` (`threeds2DAOpticID`)
  - `adyen.payto.bsb.label.bankAccountNumber` (`paytoBsbLabelBankAccountNumber`)
  - `adyen.paymentMethods.title` (`paymentMethodsTitle`). The navigation bar of the Drop-in payment method list no longer shows "Payment Methods"; it shows the amount, "Payment options" or "Save details" as its large title

### Encryption

`CardEncryptor` and `BankDetailsEncryptor` are replaced by `CheckoutEncryptor`:

| Before | After |
|---|---|
| `CardEncryptor.encrypt(card: card, with: publicKey)` | `CheckoutEncryptor.encrypt(card: card, publicKey: publicKey)` |
| `CardEncryptor.encrypt(number: number, with: publicKey)` | `CheckoutEncryptor.encrypt(field: .cardNumber, value: number, publicKey: publicKey)` |
| `CardEncryptor.encrypt(securityCode: securityCode, with: publicKey)` | `CheckoutEncryptor.encrypt(field: .securityCode, value: securityCode, publicKey: publicKey)` |
| `CardEncryptor.encrypt(expirationMonth: month, with: publicKey)` | `CheckoutEncryptor.encrypt(field: .expiryMonth, value: month, publicKey: publicKey)` |
| `CardEncryptor.encrypt(expirationYear: year, with: publicKey)` | `CheckoutEncryptor.encrypt(field: .expiryYear, value: year, publicKey: publicKey)` |
| `CardEncryptor.encrypt(password: password, with: publicKey)` | `CheckoutEncryptor.encrypt(field: .kcpPassword, value: password, publicKey: publicKey)` |
| `BankDetailsEncryptor.encrypt(accountNumber: accountNumber, with: publicKey)` | `CheckoutEncryptor.encrypt(field: .bankAccountNumber, value: accountNumber, publicKey: publicKey)` |
| `BankDetailsEncryptor.encrypt(routingNumber: routingNumber, with: publicKey)` | `CheckoutEncryptor.encrypt(field: .bankRoutingNumber, value: routingNumber, publicKey: publicKey)` |
| `CardEncryptor.encryptToken(from: card, with: publicKey)` | Removed. Encrypt each field separately. |
| `CardEncryptor.encrypt(bin: bin, with: publicKey)` | Removed. To call `/cardDetails`, encrypt the card number with `.cardNumber`. |

The card models are renamed. Their properties are unchanged:

| Before | After |
|---|---|
| `Card` | `CheckoutCard` |
| `EncryptedCard` | `CheckoutEncryptedCard` |

Other changes:

- `Card.holder` and the `holder` parameter of the initializer are removed. The holder name is never encrypted, so send it in plain text, for example as `holderName` in the `paymentMethod` object of your `/payments` request.
- Every failure throws `CheckoutEncryptor.Error`. Check its `code`: `.invalidCard` when all fields of the card are `nil`, `.invalidPublicKey` when the public key is invalid, and `.encryptionFailed` for any other failure. The original error, if any, is in `underlyingError`. `CardEncryptor.Error` and `BankDetailsEncryptor.Error` are removed.
- Values are no longer validated. Empty and non-numeric values are encrypted instead of throwing an error, so validate them before you encrypt them.
- The public key must be a 2048-bit RSA key in the format `Exponent|Modulus`, in uppercase hexadecimal: 5 characters, `|`, then 512 characters, with nothing before or after. Any other key throws `.invalidPublicKey`.

### Logging

- `AdyenLogging` is no longer public. Set the log level with `Checkout.setLogLevel(_:)` instead:

| Before | After |
|---|---|
| `AdyenLogging.isEnabled = true` | `Checkout.setLogLevel(.verbose)` |
| `AdyenLogging.isEnabled = false` | `Checkout.setLogLevel(.off)` |

- Logging is off by default, as before. `.verbose` logs everything the SDK logs, including request URLs with the client key, and request and response headers and bodies, so only use it during development.

For more details, see [Logging](guides/v6/README.md#logging).

### Amount formatting

- The `localeIdentifier:` parameter is removed from `AmountFormatter.decimalAmount(_:currencyCode:)` and both `AmountFormatter.minorUnitAmount(from:currencyCode:)` methods. The conversion between minor and major units only depends on the currency. Remove the argument.

## Migrating from v5 to v6

v6 replaces the component and delegate setup of v5 with a single `Checkout` object. You describe the integration in a `CheckoutConfiguration`, pass your callbacks as a value to `Checkout.setup`, and create Drop-in or payment components from the checkout. This section describes the v6 API by topic. Most changes listed under [6.0.0-alpha.2](#600-alpha2) also apply when you migrate from v5, and the sections below link to them where they have more detail.

For the full v6 reference, see the [v6 guides](guides/v6/README.md).

### Requirements and installation

- v6 requires iOS 16.0, Xcode 15.0 and Swift 5.9.
- v6 is only available with Swift Package Manager. If you use CocoaPods, see [CocoaPods](#cocoapods) for the products that replace each pod.
- Each Swift Package Manager product is its own module. Import the modules whose types you use, as listed in [Imports](README.md#imports).

### What replaces what

| v5 | v6 |
|---|---|
| `APIContext`, `AdyenContext` and `Payment` | `CheckoutConfiguration(environment:clientKey:analyticsConfiguration:content:)`. The amount comes from the `/sessions` response. |
| `AdyenSession.initialize(with:delegate:presentationDelegate:completion:)` | `Checkout.setup(with:configuration:callbacks:)` |
| `AdyenSessionDelegate`, `PaymentComponentDelegate` and `ActionComponentDelegate` | `CheckoutCallbacks` and `ActionOnlyCheckoutCallbacks` |
| `PresentationDelegate` | `onAction(_:)` on the callbacks value |
| `DropInComponent(paymentMethods:context:configuration:title:)` | `checkout.createDropIn()` |
| `PaymentMethods` and `paymentMethod(ofType:)` | `checkout.paymentMethods`, with `regular` and `stored` arrays |
| `CardComponent(paymentMethod:context:configuration:)` and the other component initializers | `checkout.createPaymentComponent(for:)` |
| `CardComponent.Configuration` and the other nested configuration types | `CardConfiguration`, `ApplePayConfiguration`, `ACHDirectDebitConfiguration`, `AuthenticationConfiguration`, `TwintActionConfiguration` and `DropInConfiguration` in the `CheckoutConfiguration` content block |
| `AdyenActionComponent` | The action-only flow: `Checkout.setup(configuration:callbacks:)` and `handle(action:)` |
| `RedirectComponent.applicationDidOpen(from:)` | `Checkout.handleReturn(url:)` |
| `FormComponentStyle` and the other component styles | `CheckoutTheme`, set with `CheckoutConfiguration.theme(_:)` |
| `LocalizationParameters` | `CheckoutLocalizationProvider`, set with `CheckoutConfiguration.localizationProvider(_:)` |
| `AdyenLogging.isEnabled` | `Checkout.setLogLevel(_:)` |
| `CardEncryptor` and `BankDetailsEncryptor` | `CheckoutEncryptor` |

### Session flow

##### Before (v5)

```swift
let apiContext = try APIContext(environment: .test, clientKey: clientKey)
let context = AdyenContext(apiContext: apiContext, payment: payment)

let configuration = AdyenSession.Configuration(
    sessionIdentifier: response.sessionId,
    initialSessionData: response.sessionData,
    context: context
)

AdyenSession.initialize(
    with: configuration,
    delegate: self,
    presentationDelegate: self
) { result in
    // store session
}
```

##### After (v6)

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

let checkout = try await Checkout.setup(
    with: sessionResponse,
    configuration: configuration,
    callbacks: callbacks
)
```

Keep a reference to the checkout while the payment is in progress. The `AdyenSessionDelegate` methods map to these callbacks:

| v5 | v6 |
|---|---|
| `didComplete(with:component:session:)` | `onComplete`, which receives a `CheckoutResult` |
| `didFail(with:from:session:)` | `onFailure`, which receives a `CheckoutError` |
| `didOpenExternalApplication(component:session:)` | Removed |
| `handlerForPayments(in:session:)` and `handlerForAdditionalDetails(in:session:)` | Not available. To inspect or change the data the SDK submits, use `onBeforeSubmit(_:)`. |
| `PresentationDelegate.present(component:)` | `onAction(_:)`, optional |

- `AdyenSessionResult` is replaced by `CheckoutResult`. `resultCode` is a `CheckoutResultCode`, and `encodedResult` is renamed to `sessionResult`. See [Results and errors](guides/v6/results-and-errors.md).
- Errors are reported as `CheckoutError`. Check its `code` instead of casting to component-specific error types.
- Callbacks are `@MainActor @Sendable` closures. See [Callback closures](#callback-closures).

### Advanced flow

The advanced flow, where your server makes the `/payments` and `/payments/details` calls for SDK components, is not available in v6 yet. Use the session flow for payment components and Drop-in. If your server already makes the `/payments` call and you only need the SDK to handle the returned action, use the action-only flow.

### Action-only flow

##### Before (v5)

```swift
let actionComponent = AdyenActionComponent(context: context, configuration: actionConfiguration)
actionComponent.delegate = self
actionComponent.presentationDelegate = self
actionComponent.handle(action)
```

##### After (v6)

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

checkout.handle(action: action)
```

- `ActionComponentDelegate.didProvide(_:from:)` becomes `onAdditionalDetails`. Make the `/payments/details` call from your server and return `.completion(resultCode:)` with the `resultCode` of the response. The closure can't throw, so handle errors from your server call inside it.
- `ActionComponentDelegate.didComplete(from:)` becomes the optional `onComplete`, and `didFail(with:from:)` becomes `onFailure`.
- Set `onAction(_:)` to present the action, because there is no payment component to present it on.
- `Action` is a struct. See [Actions](#actions).

### Redirects

Replace `RedirectComponent.applicationDidOpen(from:)` with `Checkout.handleReturn(url:)` in your app's URL entry points. See [Redirect return URLs](guides/v6/README.md#redirect-return-urls).

### Drop-in

##### Before (v5)

```swift
let dropInComponent = DropInComponent(
    paymentMethods: session.sessionContext.paymentMethods,
    context: context,
    configuration: dropInConfiguration
)
dropInComponent.delegate = session
present(dropInComponent.viewController, animated: true)
```

##### After (v6)

```swift
let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey
) {
    DropInConfiguration()
    CardConfiguration()
}

let checkout = try await Checkout.setup(
    with: sessionResponse,
    configuration: configuration,
    callbacks: callbacks
)

let dropIn = try checkout.createDropIn()
present(dropIn.viewController, animated: true)
```

`DropInComponent.Configuration` is split into separate configuration types in the `CheckoutConfiguration` content block:

| v5 | v6 |
|---|---|
| `card` | `CardConfiguration` |
| `applePay` | `ApplePayConfiguration` |
| `ach` | `ACHDirectDebitConfiguration` |
| `actionComponent.threeDS` | `AuthenticationConfiguration` |
| `actionComponent.twint` | `TwintActionConfiguration` |
| `allowPreselectedPaymentView` | `DropInConfiguration.startWithLastStoredPaymentMethod(_:)` |
| `allowsSkippingPaymentList` | Removed. Drop-in skips the payment method list when there is exactly one regular payment method it can show and no stored payment methods. |
| `localizationParameters` | `CheckoutConfiguration.localizationProvider(_:)` |
| `style` | `CheckoutConfiguration.theme(_:)` |

- `DropInComponentDelegate` is replaced by `CheckoutCallbacks`. Drop-in reports the result through `onComplete` and `onFailure`, and doesn't call `onAction(_:)`.
- When the shopper closes Drop-in, Drop-in dismisses itself and then calls `onFailure` with a `CheckoutError` with the `.cancelled` code. After a payment result or another failure, dismiss Drop-in yourself in `onComplete` or `onFailure`.
- `DropInConfiguration.hideStoredPaymentMethods(_:)` hides stored payment methods from the list.
- Shoppers can remove stored payment methods when the `/sessions` response allows it.

See [Drop-in](#drop-in) under 6.0.0-alpha.2 and the [Drop-in guide](guides/v6/drop-in.md).

### Payment components

##### Before (v5)

```swift
guard let paymentMethod = session.sessionContext.paymentMethods
    .paymentMethod(ofType: CardPaymentMethod.self) else { return }

let component = CardComponent(
    paymentMethod: paymentMethod,
    context: context,
    configuration: cardConfiguration
)

component.delegate = session
```

##### After (v6)

```swift
guard let card = checkout.paymentMethods.regular.first(where: { $0.type == .scheme }),
      checkout.isPaymentMethodAvailable(for: card) else { return }

let component = try checkout.createPaymentComponent(for: card)
present(component.viewController, animated: true)
```

- `checkout.paymentMethods.regular` and `checkout.paymentMethods.stored` list the payment methods of the session. Pass one of them to `createPaymentComponent(for:)`. The configuration for the component comes from `CheckoutConfiguration`.
- `checkout.isPaymentMethodAvailable(for:)` checks whether a payment method can be used on the device before you create its component.
- The payment method models of v5, such as `PaymentMethods`, `CardPaymentMethod` and `StoredCardPaymentMethod`, are replaced by new types with some of the same names. See [Payment methods](#payment-methods).
- Components are `CheckoutPaymentComponent` values with a `viewController`, `submit()` and `requiresUserInteraction`. The component classes, their delegates and `FinalizableComponent` are not public.
- To use your own submit button, set `showsSubmitButton(false)` on `CheckoutConfiguration` and call `submit()`.

See [Payment methods](guides/v6/payment-methods.md).

### Card component

##### Before (v5)

```swift
var configuration = CardComponent.Configuration()
configuration.showsHolderNameField = true
configuration.showsStorePaymentMethodField = true
configuration.showsSecurityCodeField = true
configuration.allowedCardTypes = [.visa, .masterCard]
configuration.koreanAuthenticationMode = .auto
configuration.socialSecurityNumberMode = .auto
```

##### After (v6)

```swift
let configuration = CardConfiguration()
    .showCardholderName(true)
    .showStorePaymentMethod(true)
    .showSecurityCode(true)
    .supportedCardBrands([.visa, .masterCard])
    .koreanAuthenticationVisibility(.auto)
    .socialSecurityNumberVisibility(.auto)
```

- `CardComponentDelegate.didChangeBIN(_:component:)` becomes `CardCallbacks.onBinChange(_:)`, and `didChangeCardBrand(_:component:)` becomes `CardCallbacks.onBinLookup(_:)`. See [Card callbacks](#card-callbacks).
- Address lookup uses `BillingAddressMode.lookup` and `AddressCallbacks`. See [Address lookup callbacks](#address-lookup-callbacks).
- Installments use `values` and `plans`. See [Installments configuration](#installments-configuration).
- The card scanner is bundled with `AdyenCard`. See [Card scanner](guides/v6/card.md#card-scanner).
- `CardScannerError` is no longer public. The completion of `CardScanner.createCardScanner(localizationBundle:completion:)` receives a `Result<CardScanDetails, Error>`. See [Card component](#card-component).

See the [card component guide](guides/v6/card.md).

### 3D Secure 2

Replace `AdyenActionComponent.Configuration.ThreeDS` with `AuthenticationConfiguration` in the `CheckoutConfiguration` content block:

```swift
AuthenticationConfiguration()
    .requestorAppURL(URL(string: "https://your-domain.example/adyen")!)
```

### Apple Pay

In v5, Apple Pay's `viewController` was the Apple Pay sheet, the component could only be used once, and Drop-in used `PreApplePayComponent` to show a screen with the Apple Pay button. In v6:

- `ApplePayComponent.Configuration` is replaced by `ApplePayConfiguration(paymentRequest:)`. Use `allowOnboarding(_:)` and `buttonAppearance(_:)` for the other options.
- `ApplePayComponentDelegate` and `ApplePayAuthorizationDelegate` are replaced by `ApplePayCallbacks`. See [Apple Pay callbacks](#apple-pay-callbacks).
- The component shows the Apple Pay button and can be reused. See [Apple Pay button](#apple-pay-button).
- `ApplePayComponent.Error` is replaced by `CheckoutError`. Instead of handling `deviceDoesNotSupportApplyPay`, pass the Apple Pay payment method to `checkout.isPaymentMethodAvailable(for:)`. See [Apple Pay errors](#apple-pay-errors).

See the [Apple Pay guide](guides/v6/apple-pay.md).

### Other payment methods

- ACH Direct Debit: `ACHDirectDebitComponent.Configuration` is replaced by `ACHDirectDebitConfiguration`. `showsStorePaymentMethodField`, `showsBillingAddress`, `billingAddressCountryCodes` and `shopperInformation` become the `showStorePaymentMethod(_:)`, `showBillingAddress(_:)`, `billingAddressCountryCodes(_:)` and `shopperInformation(_:)` builders.
- BACS Direct Debit: the confirmation screen is removed. See [BACS Direct Debit component](#bacs-direct-debit-component).
- Twint: `AdyenActionComponent.Configuration.Twint(callbackAppScheme:maxIssuerNumber:)` is replaced by `TwintActionConfiguration(callbackAppScheme:)` and `maxIssuerNumber(_:)`.
- `InstantPaymentMethod`, `StoredInstantPaymentMethod` and `InstantPaymentDetails` are no longer public. Payment methods that collect no details are exposed as `any RegularPaymentMethod` or `any StoredPaymentMethod`. See [Payment methods](#payment-methods).
- `PaymentMethodType` is a struct with static properties, and some properties are renamed or removed. See [Payment method type](#payment-method-type).

### Styling

Component styles, such as `FormComponentStyle`, `ListComponentStyle` and `DropInComponent.Style`, are replaced by one `CheckoutTheme` for the whole checkout. Set it with `CheckoutConfiguration.theme(_:)`. The theme sets colors. Fonts and corner radius are not configurable. `UIColor.Adyen` is no longer public. See the [theme guide](guides/v6/theme.md).

### Localization

`LocalizationParameters` is replaced by `CheckoutLocalizationProvider`, set with `CheckoutConfiguration.localizationProvider(_:)`. You can still override strings in your app's `Localizable` table, but you can no longer choose a different table, key separator or locale. Many keys are renamed to the `adyen_checkout_*` format. See the [localization guide](guides/v6/localization.md) and the localization sections under [6.0.0-alpha.2](#600-alpha2).

### Encryption

`CardEncryptor` and `BankDetailsEncryptor` are replaced by `CheckoutEncryptor`, and `Card` and `EncryptedCard` are renamed to `CheckoutCard` and `CheckoutEncryptedCard`. See [Encryption](#encryption) and the [encryption guide](guides/v6/encryption.md).

### Logging and analytics

- `AdyenLogging.isEnabled` is replaced by `Checkout.setLogLevel(_:)`. See [Logging](#logging).
- Pass `AnalyticsConfiguration` to `CheckoutConfiguration(environment:clientKey:analyticsConfiguration:content:)` instead of `AdyenContext`. See [Analytics](guides/v6/README.md#analytics).

## 5.5.0
- `telephoneNumber` property of `PrefilledShopperInformation` has been deprecated. Use the `phoneNumber` property if needed.


## 5.3.0
- The `didComplete` method signature of `AdyenSessionDelegate` has changed. You must replace `didComplete(with resultCode: SessionPaymentResultCode, component: Component, session: AdyenSession)` with `didComplete(with result: AdyenSessionResult, component: Component, session: AdyenSession)`. Use the `resultCode` inside of the `AdyenSessionResult` if needed.


## 5.2.0
- `amountToPay` property of `PaymentComponentData` has been deprecated. Use to `amount` property if needed.


## 5.0.0
- `AffirmComponent.style`, `AffirmComponent.shopperInformation` and `AffirmComponent.localizationParameters` moved into new `configuration` property `AffirmComponent.Configuration`;
- `DokuComponent.style`, `DokuComponent.shopperInformation` and `DokuComponent.localizationParameters` moved into new `configuration` property `DokuComponent.Configuration`;
- `MBWayComponent.style`, `MBWayComponent.shopperInformation` and `MBWayComponent.localizationParameters` moved into new `configuration` property `MBWayComponent.Configuration`;
- `QiwiWalletComponent.style` and `QiwiWalletComponent.localizationParameters` moved into new `configuration` property `QiwiWalletComponent.Configuration`;
- `BasicPersonalInfoFormComponent.style` and `BasicPersonalInfoFormComponent.localizationParameters` moved into new `configuration` property `BasicPersonalInfoFormComponent.Configuration`;
- `ACHDirectDebitComponent.style`, `ACHDirectDebitComponent.shopperInformation` and `ACHDirectDebitComponent.localizationParameters` moved into the `configuration` property `ACHDirectDebitComponent.Configuration`;
- `BACSDirectDebitComponent.style`, `BACSDirectDebitComponent.shopperInformation` and `BACSDirectDebitComponent.localizationParameters` moved into the `configuration` property `BACSDirectDebitComponent.Configuration`;
- `BLIKComponent.style` and `BLIKComponent.localizationParameters` moved into new `configuration` property `BLIKComponent.Configuration`;
- `BoletoComponent.style`, `BoletoComponent.shopperInformation` and `BoletoComponent.localizationParameters` moved into the `configuration` property `BoletoComponent.Configuration`;
- `IssuerListComponent.style` and `IssuerListComponent.localizationParameters` moved into new `configuration` property `IssuerListComponent.Configuration`;
- `SEPADirectDebitComponent.style` and `SEPADirectDebitComponent.localizationParameters` moved into new `configuration` property `SEPADirectDebitComponent.Configuration`;
- `ThreeDS2Component.appearanceConfiguration` and `ThreeDS2Component.redirectComponentStyle` moved to `ThreeDS2Component.configuration`;
- `CardComponent.style`, `CardComponent.shopperInformation` and `CardComponent.localizationParameters` moved into the `configuration` property `CardComponent.Configuration`;
- `DropInComponent.style` moved into the `configuration` property `DropInComponent.Configuration`;
- `AwaitComponent.style` and `AwaitComponent.localizationParameters` moved to `AwaitComponent.configuration`;
- `QRCodeComponent.style` and `QRCodeComponent.localizationParameters` moved to `QRCodeComponent.configuration`;
- `VoucherComponent.style` and `VoucherComponent.localizationParameters` moved to `VoucherComponent.configuration`;
- `RedirectComponent.style` moved to `RedirectComponent.configuration`;
- `DocumentComponent.style` and `DocumentComponent.localizationParameters` moved to `DocumentComponent.configuration`;
- `DropInComponentDelegate` has been refactored to be more transparent about which action component or payment component caused the call back;
- Method `didFinalize(with success: Bool)` for `FinalizableComponent` changed to `didFinalize(with success: Bool, completion: (() -> Void)?)`;
- Helper method `finalizeIfNeeded(with success: Bool)` for `Component` changed to `finalizeIfNeeded(with success: Bool, completion: (() -> Void)?)`;
- In `ApplePayComponent.Configuration` init parameter `payment: Payment` changed to `payment: ApplePayPayment`;
- All properties (except for `payment` and `merchantIdentifier`) are removed from `ApplePayComponent.Configuration.init()` and become mutable;
- Refactor `didOpenExternalApplication(_ component:` into `didOpenExternalApplication(component:`;
- `APIContext.init(environment: AnyAPIEnvironment, clientKey: String)` now `throws` exception if client key is invalid;
- Method `requestOrder(_ component: Component, completion: @escaping (Result<PartialPaymentOrder, Error>) -> Void)` changed to `requestOrder(for component: Component, completion: @escaping (Result<PartialPaymentOrder, Error>) -> Void)`
- Method `cancelOrder(_ order: PartialPaymentOrder)` changed to `cancelOrder(_ order: PartialPaymentOrder, component: Component)`
- `CardPaymentMethod.brands` is now a strongly typed Array of `CardType`.
- `StoredCardPaymentMethod.brands` is now a strongly typed Array of `CardType`.
- `StoredCardPaymentMethod.brand` is now a strongly typed `CardType`.
- `PaymentMethods` now has a convenient function `overrideDisplayInformation(ofPaymentMethod:with:)` to override a specific payment method title/subtitle in the DropIn list.
- Every component needs to be initialized with an `AdyenContext` instance that defines the behavior for a payment flow.
- `AnalyticsConfiguration` is the object that defines the behavior of analytics within the SDK. You can enable or disable analytics.
- `CardComponentDelegate.didChangeBIN(:component:)` provides the 8 digit bin in case the PAN is greater than 16 digits.
- `CardComponentDelegate.didSubmit(lastFour:finalBIN:component)` now has a new parameter `finalBIN` that provides the final BIN after shopper submits the card details.
