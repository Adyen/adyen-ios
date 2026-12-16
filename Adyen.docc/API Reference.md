# API Reference

The Adyen Checkout SDK API Reference.

## Checkout

The entry points for integrating the SDK.

- ``Checkout``
- ``ActionOnlyCheckout``
- ``CheckoutPaymentComponent``
- ``CheckoutDropInComponent``

## Configuration

- ``CheckoutConfiguration``
- ``CheckoutConfigurationBuilder``
- ``APIContext``
- ``AnalyticsConfiguration``
- ``DropInConfiguration``
- ``CardConfiguration``
- ``ApplePayConfiguration``
- ``ApplePayButtonAppearance``
- ``ACHDirectDebitConfiguration``
- ``AuthenticationConfiguration``
- ``TwintActionConfiguration``
- ``InstallmentConfiguration``
- ``InstallmentOptions``
- ``Installments``
- ``BillingAddressMode``
- ``CheckoutFieldVisibility``

## Payment Methods

- ``PaymentMethods``
- ``PaymentMethod``
- ``RegularPaymentMethod``
- ``StoredPaymentMethod``
- ``CardPaymentMethod``
- ``StoredCardPaymentMethod``
- ``PaymentMethodType``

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

## Actions

- ``Action``
- ``ActionData``
- ``ActionType``
- ``ActionComponentData``
- ``AdditionalDetails``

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

## Card Scanner

- ``CardScanner``
- ``CardScanDetails``
- ``CardScannerError``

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

## Models

- ``Amount``
- ``Environment``
- ``PostalAddress``
- ``AddressLookupResult``
- ``ShopperName``
- ``ShopperInteraction``
- ``PrefilledShopperInformation``
- ``Issuer``
- ``PhoneNumber``
- ``PhoneExtension``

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
