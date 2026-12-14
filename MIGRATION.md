#  Migration Notes

## 6.0.0-alpha.2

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
| `pod 'Adyen/CashAppPay'` | `AdyenCashAppPay` |
| `pod 'Adyen/AdyenTwint'` | `AdyenTwint` |
| `pod 'Adyen/SwiftUI'` | `AdyenSwiftUI` |
| `pod 'Adyen/DelegatedAuthentication'` | `AdyenDelegatedAuthentication` |
| `pod 'Adyen/CardScanner'`, `pod 'AdyenCardScanner'` | `AdyenCardScanner` |

- With CocoaPods, all subspecs are compiled into a single `Adyen` module. With Swift Package Manager, each product is its own module, so import the modules you use (for example `import AdyenCheckout`, `import AdyenUI`, `import AdyenCard`) next to `import Adyen`.

### Internal types

- `AdyenContext`, `AdyenContextAware` and `Component` are no longer public. Components are created through `Checkout` and cannot be constructed or subclassed directly, so these types are not needed in integrations.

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

### Drop-in vouchers

- Closing a voucher in Drop-in with the Cancel button calls `onComplete`. `CheckoutResult.resultCode` holds the result code of the `/payments` response that returned the voucher, typically `presentToShopper`. BACS Direct Debit mandates behave the same way, as they are presented as vouchers.

### Issuer list component

Before, selecting an issuer in an issuer list, such as EPS or Online Banking Poland, started the payment right away.

Now the shopper selects an issuer and confirms with the Continue button:

- Selecting an issuer no longer starts the payment. The payment starts when the shopper taps Continue. Without a
  selection, the component shows an error.
- To use your own submit button, set `showsSubmitButton(false)` on `CheckoutConfiguration` and call `submit()` on the
  component when the shopper taps it. The Continue button is hidden, so the payment only starts when you call `submit()`.
- The title and the search bar are navigation bar items. To display them, embed the component's `viewController` in a
  `UINavigationController`.
- Drop-in always shows the Continue button.
- Override the description above the list and the error shown without a selection with `CheckoutLocalizationKey.issuerListDescription` and `.issuerListErrorNoSelection` in your `CheckoutLocalizationProvider`.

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

### Payment methods

`Checkout` now returns lightweight public payment method values from `AdyenCheckout` and resolves components by payment method `id` instead of `PaymentMethodType`. This lets you select individual entries that share a type, such as split credit and debit cards or multiple gift card brands.

- The payment method model types in `Adyen` are no longer public: `PaymentMethodsModel`, `PaymentMethodModel`, `StoredPaymentMethodModel`, `PartialPaymentMethodModel` and all `*PaymentMethodModel` types. Use `Checkout.paymentMethods` and the public `PaymentMethod` types in `AdyenCheckout` instead.
- `PaymentMethodType`, `CardFundingSource`, `Issuer` and `PhoneExtension` remain public in `Adyen`.
- The unused typealiases `DokuWalletPaymentMethod`, `AlfamartPaymentMethod` and `IndomaretPaymentMethod` are removed.

#### New public types in `AdyenCheckout`

- `PaymentMethod`: protocol refining `Sendable` (so `RegularPaymentMethod`, `StoredPaymentMethod`, and all conforming types are `Sendable`) with get-only `id: String`, `type: PaymentMethodType`, and `name: String`.
- `RegularPaymentMethod`: protocol refining `PaymentMethod` for regular (non-stored) payment methods.
- `StoredPaymentMethod`: protocol refining `PaymentMethod` for stored payment methods. It is a sibling of `RegularPaymentMethod` and does not refine it.
- `CardPaymentMethod`: struct conforming to `RegularPaymentMethod` with `id`, `type`, `name`, `brands: [CardBrand]`, and `fundingSource: CardFundingSource?`.
- `StoredCardPaymentMethod`: struct conforming to `StoredPaymentMethod` with `id`, `type`, `name`, `brand: CardBrand`, `lastFour: String`, `expiryMonth: String`, and `expiryYear: String`. Stored Bancontact cards are also represented as `StoredCardPaymentMethod` with `brand == .bcmc` and their decoded `type` (usually `.scheme`).
- `PaymentMethods`: `Sendable` struct with `regular: [any RegularPaymentMethod]` and `stored: [any StoredPaymentMethod]`, in response order.

These structs have no public initializers and do not conform to `Codable`. Card-like methods such as regular Bancontact are exposed as `CardPaymentMethod`; check `type` (`.scheme` or `.bcmc`) to distinguish them. Non-card payment methods are exposed through `any RegularPaymentMethod` and `any StoredPaymentMethod`.

#### `Checkout` API changes

| Before | After |
|---|---|
| `checkout.paymentMethods` (`[PaymentMethod]`) | `checkout.paymentMethods` (`PaymentMethods`, with `.regular` and `.stored`) |
| `checkout.storedPaymentMethods` | Removed. Use `checkout.paymentMethods.stored`. |
| `try checkout.createPaymentComponent(for: .scheme)` | Select an entry from `checkout.paymentMethods.regular` and call `try checkout.createPaymentComponent(for: paymentMethod)`. |
| `try checkout.createPaymentComponent(for: storedId)` | Select an entry from `checkout.paymentMethods.stored` and call `try checkout.createPaymentComponent(for: paymentMethod)`. |
| `checkout.isPaymentMethodAvailable(for: .applePay)` | Select an entry from `checkout.paymentMethods` and call `checkout.isPaymentMethodAvailable(for: paymentMethod)`. |

##### Before

```swift
if checkout.isPaymentMethodAvailable(for: .scheme) {
    let component = try checkout.createPaymentComponent(for: .scheme)
}

if let storedCard = checkout.storedPaymentMethods.first {
    let component = try checkout.createPaymentComponent(for: storedCard.identifier)
}
```

##### After

```swift
// Select a debit or credit card entry by fundingSource
let cards = checkout.paymentMethods.regular
    .compactMap { $0 as? CardPaymentMethod }
    .filter { $0.type == .scheme }
if let debitCard = cards.first(where: { $0.fundingSource == .debit }),
   checkout.isPaymentMethodAvailable(for: debitCard) {
    let component = try checkout.createPaymentComponent(for: debitCard)
}

// Select a stored card entry
let storedCards = checkout.paymentMethods.stored.compactMap { $0 as? StoredCardPaymentMethod }
if let storedCard = storedCards.first,
   checkout.isPaymentMethodAvailable(for: storedCard) {
    let component = try checkout.createPaymentComponent(for: storedCard)
}

// Select a gift card entry by name (see Gift cards note below)
if let giftCard = checkout.paymentMethods.regular.first(where: { $0.type == .giftCard && $0.name == "Givex" }) {
    let isAvailable = checkout.isPaymentMethodAvailable(for: giftCard)
}
```

#### Identifier semantics and errors

- `PaymentMethod.id` is an opaque identifier. Do not parse it or persist it across sessions.
- For a given `Checkout` instance, `checkout.paymentMethods` returns the same entries with the same `id` values in the same order for the lifetime of that `Checkout`.
- For regular payment methods, `id` is a random UUID generated when the `Checkout` is created. It is not stable across separate `Checkout` instances.
- For stored payment methods, `id` is the backend identifier of the stored payment method.
- `isPaymentMethodAvailable(for:)` and `createPaymentComponent(for:)` look up the entry in the current `Checkout` by `id` only.
- Passing a payment method whose `id` is not in the current `Checkout` (for example, a regular entry kept from an earlier `Checkout` instance) causes `isPaymentMethodAvailable(for:)` to return `false` and `createPaymentComponent(for:)` to throw `CheckoutError` with `code == .paymentMethodFailure` and a `"not found"` message.

#### Gift cards

- Gift card entries appear in `checkout.paymentMethods.regular` with `type == .giftCard` and distinct `id` values, so multiple gift card brands can be distinguished by `name`.
- Gift card components are not yet supported in `Checkout`: `isPaymentMethodAvailable(for:)` returns `false` and `createPaymentComponent(for:)` throws `CheckoutError` with `code == .paymentMethodFailure` (`"Payment method giftcard is not supported."`).

### Colors

- `UIColor.Adyen` is no longer public. Customize colors through `CheckoutTheme` and `CheckoutColors` instead, and pass the theme with `CheckoutConfiguration.theme(_:)`.

### Store payment method strings

- The card store payment method toggle now reads "Remember my card details for future payments" in English. Its localization key was renamed from `adyen.card.storeDetailsButton` to `adyen_checkout_card_store_details_label`, and `CheckoutLocalizationKey.cardStorePaymentMethod` was renamed to `CheckoutLocalizationKey.cardStoreDetailsLabel`. If you override this string in your own strings table or through a `CheckoutLocalizationProvider`, rename your overrides to keep the custom text.
- ACH Direct Debit and Cash App Pay no longer use the card store details key for their store payment method toggle. They use the new `adyen_checkout_store_details_label` key. If you override this string in your own strings table, add the new key to keep the custom text for these components.
- `CheckoutLocalizationKey.cardStoreDetailsLabel` now only changes the card toggle.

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

The `encryptedCard` parameter of the `CardDetails`, `GiftCardDetails` and `MealVoucherDetails` initializers now takes a `CheckoutEncryptedCard`.

Other changes:

- `Card.holder` and the `holder` parameter of the initializer are removed. The holder name is never encrypted, so send it in plain text, for example as `holderName` of `CardDetails`.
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

## 6.0.0-alpha.1

See also:

- [guides/v6/README.md](guides/v6/README.md)
- [guides/v6/card.md](guides/v6/card.md)
- [guides/v6/theme.md](guides/v6/theme.md)

### Drop-in configuration

Drop-in-specific behavior is configured through `DropInConfiguration` in the `CheckoutConfiguration` DSL. Component configuration,
localization, and styling remain checkout-wide or component-specific:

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
```

`hideStoredPaymentMethods` affects only the payment method list. It remains independent from
`startWithLastStoredPaymentMethod`, so Drop-in can start with a stored method while hiding the stored section from the list.

Stored payment method removal is available only through Session Checkout when enabled by the session response.

Drop-in now always skips the payment method list when exactly one presentable regular payment method is available. The former
`allowsSkippingPaymentList` merchant setting has been removed, and its previous default of `false` no longer applies.

`CheckoutConfiguration.showsSubmitButton(_:)` applies only to components created with `createPaymentComponent`. Drop-in
ignores it and always shows the submit buttons of the components it presents.

### Drop-in creation

In v5, merchants initialized `DropInComponent` directly, supplied component and action configuration through its nested
configuration types, and implemented Drop-in delegates.

In v6, add `DropInConfiguration` and payment-method configurations to `CheckoutConfiguration`, set up Checkout, and create
the public Drop-in facade from the resulting flow:

```swift
let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey
) {
    DropInConfiguration()
        .hideStoredPaymentMethods(false)
        .startWithLastStoredPaymentMethod(true)

    CardConfiguration()
    AuthenticationConfiguration()
        .requestorAppURL(URL(string: "https://your-domain.example/adyen")!)
}

let callbacks = CheckoutCallbacks(
    onComplete: { result in
        print(result.resultCode)
    },
    onFailure: { error in
        print(error.localizedDescription)
    }
)

let checkout = try await Checkout.setup(
    with: sessionResponse,
    configuration: configuration,
    callbacks: callbacks
)

let dropIn = try checkout.createDropIn()
present(dropIn.viewController, animated: true)
```

Retain both the checkout flow and `CheckoutDropInComponent` while Drop-in is active. Each `createDropIn()` call returns a
fresh component. Creation throws `CheckoutError` with code `.paymentMethodFailure` when no supported payment method can be
assembled.

`CheckoutDropInComponent` exposes only its `viewController`. The underlying Drop-in implementation and its v5 delegates are
not part of the v6 public API.

### Core objects

#### Generic payment models

In 6.0.0-alpha.1, the following models were renamed. They are no longer public in 6.0.0-alpha.2; see [Payment methods](#payment-methods) and [Payment and action details](#payment-and-action-details).

| Before | After |
|---|---|
| `InstantPaymentMethod` | `GenericPaymentMethod` |
| `StoredInstantPaymentMethod` | `StoredGenericPaymentMethod` |
| `InstantPaymentDetails` | `GenericPaymentDetails` |

#### Sessions flow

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
        print(result.resultCode)
    },
    onFailure: { error in
        print(error.localizedDescription)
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

#### Advanced flow

The advanced flow is not available in this release. Use the session flow for payment components.
The `Checkout.setup(with: PaymentMethods, configuration:callbacks:)` overload, `AdvancedCheckoutCallbacks`,
`CheckoutSubmitHandler`, `SubmitResult`, `PartialPayment`, `PaymentComponentData`, `PartialPaymentOrder` and
`BrowserInfo` are package-only and cannot be used by merchant integrations. In the session flow, inspect or patch
shopper data with `CheckoutCallbacks.onBeforeSubmit(_:)`, which receives `BeforeSubmitData`.
`AdvancedCheckoutResult` remains public because action-only completion callbacks use it.

#### Checkout callbacks

Pass callbacks to `Checkout.setup(..., callbacks:)` rather than chaining them on the returned checkout.
`CheckoutCallbacks(onComplete:onFailure:)` requires both result handlers for session checkout. Session setup now returns
`Checkout`; `SessionCheckout` has been removed, and `SessionCheckoutResult` is renamed to `CheckoutResult`.
`CheckoutResult.sessionResult` is now optional (`String?`) because the `/sessions/{sessionId}/payments` and
`/sessions/{sessionId}/paymentDetails` responses can omit it. Unwrap it before passing it to the `/sessions/{sessionId}` endpoint.
Use `.onBeforeSubmit` and `.onAction` on the callbacks value for optional behavior. Modifiers return a copy, so retain the returned value.

Action-only setup requires `ActionOnlyCheckoutCallbacks(onAdditionalDetails:onFailure:)`. Its `.onComplete` and `.onAction`
modifiers are optional. All handlers are supplied before setup, and callbacks cannot be changed on an active checkout.

`CheckoutCallbacks`, `ActionOnlyCheckoutCallbacks`, `CardCallbacks`, `AddressCallbacks` and `ApplePayCallbacks` conform to
`Sendable`, and `CheckoutAdditionalCallbacks` refines `Sendable`. Every closure passed to these types is `@MainActor @Sendable`
and runs on the main actor. With strict concurrency checking enabled, a closure can't mutate captured local variables or
capture non-`Sendable` values; capture main-actor-isolated objects, such as view models, instead.

#### Checkout instances

`Checkout` is now a final instance class as well as the setup entry point. Replace `PaymentCheckout` type annotations
with `Checkout`; static calls such as `Checkout.setup(...)` and `Checkout.handleReturn(url:)` keep their names.
`ActionOnlyCheckout` remains a separate final class and does not expose payment component or Drop-in creation.

`BaseCheckout` is removed. The two checkout types no longer share a public superclass; update helpers, extensions,
and stored properties that previously used it. Each checkout owns its core directly, and flow-specific callback
requirements remain unchanged.

#### Available payment methods

`checkout.paymentMethods` returns a `PaymentMethods` value with `regular: [any RegularPaymentMethod]` and `stored: [any StoredPaymentMethod]`, in response order:

```swift
let paymentMethods = checkout.paymentMethods.regular
let storedPaymentMethods = checkout.paymentMethods.stored
```

Both arrays are empty when no payment methods are returned. See [`Checkout` API changes](#checkout-api-changes) for the removed APIs and how to select entries and create components.

#### Payment method availability

In v5, a payment method that couldn't be used on the device only failed when you created its component, for example `ApplePayComponent` throwing `deviceDoesNotSupportApplePay`. In v6, `Checkout` lets you check first:

```swift
if let applePay = checkout.paymentMethods.regular.first(where: { $0.type == .applePay }),
   checkout.isPaymentMethodAvailable(for: applePay) {
    let component = try checkout.createPaymentComponent(for: applePay)
}
```

`isPaymentMethodAvailable(for:)` never throws. It returns `false` when the payment method isn't in the checkout's payment methods, or when the device or configuration doesn't meet its requirements. Payment methods without such requirements return `true`. Drop-in uses the same check to hide unavailable payment methods.

#### Action presentation

Both `CheckoutCallbacks` and `ActionOnlyCheckoutCallbacks` expose the optional `onAction(_:)` modifier, invoked once the SDK has built the view controller for an action. It hands over both the action's `ActionData` and the `UIViewController`, so you decide how the action is presented:

```swift
.onAction { actionData, actionViewController in
    print(actionData.type)
    navigationController.present(actionViewController, animated: true)
}
```

`ActionData.type` is an `ActionType`, a `RawRepresentable` struct with the known values `redirect`, `nativeRedirect`, `threeDS2`, `sdk`, `qrCode`, `await` and `voucher`. It is a struct rather than an enum so that new action types do not break exhaustive `switch` statements in your code — always handle unknown values. BACS Direct Debit mandates are returned as `voucher` actions and are surfaced as such. When no handler is set, the SDK presents the view controller on the payment component that started the flow; in the action-only flow there is no such component, so a handler is required.

`onAction(_:)` replaces the `presentationDelegate:` parameter of `Checkout.setup(...)`, which has been removed along with the public `PresentationDelegate` protocol. Drop the argument and the conformance from your integration.

Drop-in presents actions within its own navigation stack, so `onAction(_:)` is not invoked for actions raised inside a Drop-in flow.

#### Summary

- `Checkout.setup(...)` replaces `AdyenSession.initialize(...)` for the new public v6 flows.
- `CheckoutConfiguration` replaces flow-specific setup objects as the main integration entry point.
- Closure callbacks replace the public delegate-first flow setup for submission and completion handling.
- `Checkout` creates payment components for the active flow. The advanced flow is not available in this release.
- `Checkout.handleReturn(url:)` replaces `RedirectComponent.applicationDidOpen(from:)`, which is no longer public. Call it wherever your app receives incoming URLs; see [Redirect return URLs](guides/v6/README.md#redirect-return-urls).
- `isPaymentMethodAvailable(for:)` checks whether a payment method can be used on the device before creating its component.
- `onAction(_:)` exposes the action's `ActionData` and the `UIViewController` the SDK built for it.
- `PresentationDelegate` and the `presentationDelegate:` parameter of `Checkout.setup(...)` are removed in favour of `onAction(_:)`.
- Theme and localization are configured on `CheckoutConfiguration` through `theme(_:)` and `localizationProvider(_:)`.
- Callback handler typealiases, including `CheckoutAdditionalDetailsHandler`, `CheckoutBeforeSubmitHandler` and `CheckoutActionHandler`, are now package-only. Public callback methods declare the closure signature inline. If your integration explicitly names a handler typealias, replace it with the corresponding closure type; move closure-based calls onto the callbacks value passed to setup.
- `FinalizableComponent` and `Component.finalizeIfNeeded(with:completion:)` are no longer public, and `DropInComponent` no longer conforms to `FinalizableComponent`. Checkout ends the payment in the component itself and then reports the result through `onComplete` or `onFailure`.

### Card component

#### Configuration object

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

The card scanner is bundled with `AdyenCard` by default. `CardConfiguration` offers `showCardScanner(_:)` (default `true`) to control whether the card scanner button is shown in the card number field. To use the scanner, set `NSCameraUsageDescription` in your app's `Info.plist`; without it the scanner button is hidden.

#### Sessions flow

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
let callbacks = CheckoutCallbacks(
    onComplete: { result in
        print(result.resultCode)
    },
    onFailure: { error in
        print(error.localizedDescription)
    }
)

let checkout = try await Checkout.setup(
    with: sessionResponse,
    configuration: configuration,
    callbacks: callbacks
)

guard let paymentMethod = checkout.paymentMethods.regular.first(where: { $0.type == .scheme }) else { return }
let component = try checkout.createPaymentComponent(for: paymentMethod)
```

#### Callback migration

- `CardComponentDelegate.didChangeBIN` -> `CardCallbacks.onBinChange(_:)`
  The callback receives the first 6 digits of the card number and fires only when that value changes, so it is
  silent for digits 7–15. It sends the first 8 digits once the card number is valid and has at least 16 digits,
  goes back to 6 digits if the number is no longer valid, and sends an empty string when the field is cleared.
- card brand detection callbacks -> `CardCallbacks.onBinLookup(_:)`
- component styling moves from per-component form styling to checkout-wide `CheckoutTheme`

The interim `CardConfiguration.onBinChange(_:)` and `onBinLookup(_:)` modifiers have been removed.
Put `CardCallbacks` in the additional callbacks block of `CheckoutCallbacks`, not in `CheckoutConfiguration`
or a trailing block on `Checkout.setup`:

```swift
let callbacks = CheckoutCallbacks(
    onComplete: { result in
        print(result.resultCode)
    },
    onFailure: { error in
        print(error.localizedDescription)
    }
) {
    CardCallbacks()
        .onBinChange { binValue in
            print(binValue)
        }
        .onBinLookup { data in
            print(data.brands)
        }
}
```

The block is optional and supports conditional entries. When a callback type appears more than once,
the last whole value replaces the earlier value. Additional callbacks apply to both standalone components
and components created inside Drop-in. Action-only callbacks do not accept an additional callbacks block.

#### Address lookup callbacks

`BillingAddressMode.lookup` now accepts only `hideForCardBrands`. Move its former `onAddressLookup` closure
into `AddressCallbacks(onAddressLookup:)`, and its optional `onAddressSelected` closure into the
`AddressCallbacks.onAddressSelected(_:)` modifier. Include that value in the same checkout callbacks block
as `CardCallbacks`. Configure the UI separately with `CardConfiguration().billingAddressMode(.lookup())`.

The lookup closure still receives a search term and asynchronously returns `[AddressLookupResult]`.
The selection closure still receives the selected result and asynchronously returns a `PostalAddress`,
or throws. Without the selection handler, the result's postal address is used as-is.
Both closures are now `@MainActor @Sendable` and start on the main actor. Await your address service
rather than doing slow synchronous work in them.
When a card configuration uses `.lookup()` and the checkout callbacks contain no `AddressCallbacks`,
`Checkout.setup` throws `CheckoutError` with the `.invalidConfiguration` code before making any network request.

#### Installments configuration

The installments public API is aligned across the Adyen SDKs. `InstallmentOptions` takes `values` and a typed `plans`
list instead of `monthValues` and an `includesRevolving` flag, and gains an optional `preselectedValue`.

##### Before (v5)

```swift
let options = InstallmentOptions(monthValues: [2, 3], includesRevolving: false)
var configuration = CardComponent.Configuration()
configuration.installmentConfiguration = InstallmentConfiguration(
    cardBasedOptions: [.visa: InstallmentOptions(maxInstallmentMonth: 8, includesRevolving: true)],
    defaultOptions: options
)
```

##### After (v6)

```swift
let options = InstallmentOptions(values: [2, 3])
let configuration = CardConfiguration()
    .installmentConfiguration(
        InstallmentConfiguration(
            defaultOptions: options,
            cardBasedOptions: [.visa: InstallmentOptions(maxInstallments: 8, plans: [.regular, .revolving])]
        )
    )
```

- `monthValues` is renamed to `values`, and values are `Int` instead of `UInt`.
- `maxInstallmentMonth` is renamed to `maxInstallments`.
- `includesRevolving: Bool` is replaced by `plans: [InstallmentOptions.Plan]`, defaulting to `[.regular]`.
- `InstallmentOptions` gains an optional `preselectedValue`, the installment count pre-selected in the UI.
- The `regularInstallmentMonths` property is renamed to `values`, and the `includesRevolving` property is replaced by `plans`.
- The `InstallmentConfiguration` initializer parameters are reordered to
  `(defaultOptions, cardBasedOptions, showInstallmentAmount)`.
- Installments are no longer shown for card payment methods with a `debit` funding source.

### Apple Pay component

In v5, Apple Pay's `viewController` was the Apple Pay sheet, and the component could only be used once. `PreApplePayComponent`
showed an intermediate screen with the Apple Pay button.

In v6, the Apple Pay component shows the Apple Pay button itself:

- `viewController` is a screen that contains only the Apple Pay button. Presenting it no longer opens the Apple Pay sheet.
  When `showsSubmitButton(false)` is set on `CheckoutConfiguration`, the screen is empty.
- To use your own Apple Pay button, call `submit()` on the component when the shopper taps it. This opens the Apple Pay sheet.
- The component can be reused after the shopper cancels the sheet or a payment fails.
- An invalid payment request no longer makes creating the component fail. When the sheet can't be opened, `onFailure`
  receives a `CheckoutError` with the `.invalidConfiguration` code.
- `ApplePayComponent.Error` is no longer public. Apple Pay errors are reported as `CheckoutError`: `.invalidConfiguration`
  for an invalid configuration or payment request, and `.paymentMethodFailure` when the device or wallet can't make the
  payment. `message` describes the specific problem.
- `ApplePayConfiguration(paymentRequest:)` throws `CheckoutError` with the `.invalidConfiguration` code when the payment
  request is invalid, for example when `merchantIdentifier` is empty or the grand total is negative.
- Drop-in shows the Apple Pay button above the payment methods list, also when `showsSubmitButton(false)` is set.
- `onComplete` and `onFailure` are called after the Apple Pay sheet has shown the result and is dismissed.
- When `onSelectShippingContact`, `onSelectShippingMethod`, `onChangeCouponCode` or `onSelectPaymentMethod` returns
  invalid summary items, the Apple Pay sheet closes and `onFailure` is called once with a `CheckoutError` with the
  `.invalidConfiguration` code. The shopper can't continue paying with the previous items.

Set the button's type, style and corner radius with `ApplePayButtonAppearance`. If you don't set a corner radius, the button keeps the system's default corner radius:

```swift
try ApplePayConfiguration(paymentRequest: paymentRequest)
    .buttonAppearance(ApplePayButtonAppearance(buttonType: .buy, buttonStyle: .black, cornerRadius: 8))
```

#### Apple Pay callbacks

The `onAuthorize(_:)`, `onSelectShippingContact(_:)`, `onSelectShippingMethod(_:)`, `onChangeCouponCode(_:)` and
`onSelectPaymentMethod(_:)` modifiers moved from `ApplePayConfiguration` to `ApplePayCallbacks`. Their closures are now
`@MainActor @Sendable`; the parameters and return types are unchanged. Put `ApplePayCallbacks` in the additional callbacks block of `CheckoutCallbacks`, and keep only
configuration in `ApplePayConfiguration`.

##### Before

```swift
let configuration = try CheckoutConfiguration(environment: .test, clientKey: clientKey) {
    try ApplePayConfiguration(paymentRequest: paymentRequest)
        .onAuthorize { payment in
            PKPaymentAuthorizationResult(status: .success, errors: nil)
        }
        .onSelectShippingMethod { shippingMethod, summaryItems in
            PKPaymentRequestShippingMethodUpdate(paymentSummaryItems: summaryItems)
        }
}
```

##### After

```swift
let configuration = try CheckoutConfiguration(environment: .test, clientKey: clientKey) {
    try ApplePayConfiguration(paymentRequest: paymentRequest)
}

let callbacks = CheckoutCallbacks(
    onComplete: { result in
        print(result.resultCode)
    },
    onFailure: { error in
        print(error.localizedDescription)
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

### BACS Direct Debit component

In v5, the BACS Direct Debit component had two screens: the shopper filled in the form, then reviewed their details on a
confirmation screen before paying.

In v6, the component has a single screen:

- The shopper pays directly from the form. The confirmation screen is removed.
- To use your own submit button, set `showsSubmitButton(false)` on `CheckoutConfiguration` and call `submit()` on the
  component when the shopper taps it.
- Create the component by picking the `.bacsDirectDebit` entry from `checkout.paymentMethods.regular` and passing it to
  `checkout.createPaymentComponent(for:)`.
- `BACSDirectDebitDetails` has a new `shopperEmail` property containing the email address the shopper entered. The
  initializer has a matching `shopperEmail` parameter that defaults to `nil`, so existing code keeps compiling.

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
- `AnalyticsConfiguration` is the object that defines the behavior of analytics within the SDK. Merchants can enable/disable analytics.
- `CardComponentDelegate.didChangeBIN(:component:)` provides the 8 digit bin in case the PAN is greater than 16 digits.
- `CardComponentDelegate.didSubmit(lastFour:finalBIN:component)` now has a new parameter `finalBIN` that provides the final BIN after shopper submits the card details.
