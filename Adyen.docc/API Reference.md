# API Reference

The Adyen Checkout SDK API Reference. Symbol links refer to public types in `Adyen`; types from other SDK modules are shown as code.

## Checkout

The entry points for integrating the SDK.

- `Checkout`
- `ActionOnlyCheckout`
- `CheckoutPaymentComponent`

## Configuration

- `CheckoutConfiguration`
- `CheckoutConfigurationBuilder`
- ``APIContext``
- ``AnalyticsConfiguration``
- `CardConfiguration`
- `ApplePayConfiguration`
- `AuthenticationConfiguration`
- ``InstallmentConfiguration``
- ``InstallmentOptions``
- ``Installments``
- `BillingAddressMode`
- ``CheckoutFieldVisibility``

## Checkout Results and Callbacks

- `CheckoutCallbacks`
- `ActionOnlyCheckoutCallbacks`
- ``CheckoutAdditionalCallbacks``
- `CheckoutAdditionalCallbacksBuilder`
- `CardCallbacks`
- ``AddressCallbacks``
- `ApplePayCallbacks`
- ``CheckoutResultCode``
- ``CheckoutError``
- ``AdvancedCheckoutResult``
- ``CheckoutResult``
- ``SessionResponse``
- ``BeforeSubmitData``
- ``BeforeSubmitResult``
- ``AdditionalDetailsResult``
- ``DelegatedAuthenticationData``

## Payment Methods

Use `Checkout.paymentMethods` in `AdyenCheckout` to select public payment method values. The decoded payment method models in `Adyen` are not public.

The following types are public in `AdyenCheckout`:

- `PaymentMethods`
- `PaymentMethod`
- `RegularPaymentMethod`
- `StoredPaymentMethod`
- `CardPaymentMethod`
- `StoredCardPaymentMethod`

## Actions

- ``Action``
- ``ActionData``
- ``ActionType``

## Card Utilities

- ``CardBrand``
- ``CardFundingSource``
- `CardExpiryDateFormatter`
- `CardExpiryDateValidator`
- `CardNumberFormatter`
- `CardNumberValidator`
- `CardSecurityCodeFormatter`
- `CardSecurityCodeValidator`
- `BinLookupData`
- `BinLookupBrand`
- `threeDS2SdkVersion`

## Encryption

- `CheckoutEncryptor`
- `CheckoutCard`
- `CheckoutEncryptedCard`

## Theming and UI

- `CheckoutTheme`
- `CheckoutColors`
- `CheckoutConfigurable`
- `ViewStyle`
- `TintableStyle`
- `ContainerView`
- `RedirectComponentStyle`

## Public Protocols

- ``AdditionalDetails``

## Models

- ``Amount``
- ``Environment``
- ``ActionComponentData``
- ``PostalAddress``
- ``AddressLookupResult``
- ``ShopperName``
- ``ShopperInteraction``
- ``PrefilledShopperInformation``
- ``Issuer``
- ``PhoneNumber``
- ``PhoneExtension``
- ``PaymentMethodType``

## Utilities

- ``CheckoutLogLevel``
- ``LogoURLProvider``
- ``AmountFormatter``
- ``NumericFormatter``
- ``BrazilSocialSecurityNumberFormatter``
- ``IBANFormatter``
- ``Validator``
- ``LengthValidator``
- ``NumericStringValidator``
- ``AdyenObservable``
- ``adyenSdkVersion``

## Localization

- ``CheckoutLocalizationProvider``
- ``CheckoutLocalizationKey``
