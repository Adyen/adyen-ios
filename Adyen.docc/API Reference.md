# API Reference

The Adyen Checkout SDK API Reference.

## Checkout

The entry points for integrating the SDK.

- ``Checkout``
- ``ActionOnlyCheckout``
- ``CheckoutPaymentComponent``

## Configuration

- ``CheckoutConfiguration``
- ``CheckoutConfigurationBuilder``
- ``APIContext``
- ``AnalyticsConfiguration``
- ``CardConfiguration``
- ``ApplePayConfiguration``
- ``AuthenticationConfiguration``
- ``InstallmentConfiguration``
- ``InstallmentOptions``
- ``Installments``
- ``BillingAddressMode``
- ``CheckoutFieldVisibility``

## Checkout Results and Callbacks

- ``CheckoutCallbacks``
- ``ActionOnlyCheckoutCallbacks``
- ``CheckoutAdditionalCallbacks``
- ``CheckoutAdditionalCallbacksBuilder``
- ``CardCallbacks``
- ``AddressCallbacks``
- ``ApplePayCallbacks``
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
- ``RedirectAction``
- ``AwaitAction``
- ``RedirectableAwaitAction``
- ``QRCodeAction``
- ``SDKAction``
- ``DocumentAction``
- ``TwintSDKAction``
- ``TwintSDKData``
- ``WeChatPaySDKAction``
- ``WeChatPaySDKData``

### Voucher actions

- ``AnyVoucherAction``
- ``VoucherAction``
- ``GenericVoucherAction``
- ``BoletoVoucherAction``
- ``DokuVoucherAction``
- ``MultibancoVoucherAction``
- ``OXXOVoucherAction``
- ``EContextATMVoucherAction``
- ``EContextStoresVoucherAction``

### 3D Secure 2

- ``ThreeDS2Action``
- ``ThreeDS2FingerprintAction``
- ``ThreeDS2ChallengeAction``

## Card Utilities

- ``CardBrand``
- ``CardFundingSource``
- ``CardExpiryDateFormatter``
- ``CardExpiryDateValidator``
- ``CardNumberFormatter``
- ``CardNumberValidator``
- ``CardSecurityCodeFormatter``
- ``CardSecurityCodeValidator``
- ``BinLookupData``
- ``BinLookupBrand``
- ``threeDS2SdkVersion``

## Encryption

- ``CheckoutEncryptor``
- ``CheckoutCard``
- ``CheckoutEncryptedCard``

## Theming and UI

- ``CheckoutTheme``
- ``CheckoutColors``
- ``CheckoutConfigurable``
- ``ViewStyle``
- ``TintableStyle``
- ``ContainerView``
- ``RedirectComponentStyle``

## Public Protocols

- ``Component``
- ``AdditionalDetails``
- ``PresentationDelegate``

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
