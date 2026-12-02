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

- ``PaymentMethodsModel``

### Abstract payment methods

- ``PaymentMethodModel``
- ``StoredPaymentMethodModel``
- ``AnyCardPaymentMethodModel``
- ``PartialPaymentMethodModel``
- ``IssuerListPaymentMethodModel``
- ``GenericPaymentMethodModel``

### Card payment methods

- ``CardPaymentMethodModel``
- ``BCMCPaymentMethodModel``
- ``StoredCardPaymentMethodModel``
- ``StoredBCMCPaymentMethodModel``

### Other payment methods

- ``ACHDirectDebitPaymentMethodModel``
- ``AffirmPaymentMethodModel``
- ``ApplePayPaymentMethodModel``
- ``AtomePaymentMethodModel``
- ``BACSDirectDebitPaymentMethodModel``
- ``BLIKPaymentMethodModel``
- ``BoletoPaymentMethodModel``
- ``CashAppPayPaymentMethodModel``
- ``DokuPaymentMethodModel``
- ``EContextPaymentMethodModel``
- ``GiftCardPaymentMethodModel``
- ``MBWayPaymentMethodModel``
- ``MealVoucherPaymentMethodModel``
- ``OnlineBankingPaymentMethodModel``
- ``PayByBankUSPaymentMethodModel``
- ``PayToPaymentMethodModel``
- ``QiwiWalletPaymentMethodModel``
- ``SEPADirectDebitPaymentMethodModel``
- ``SevenElevenPaymentMethodModel``
- ``TwintPaymentMethodModel``
- ``UPIPaymentMethodModel``
- ``WeChatPayPaymentMethodModel``

### Stored payment methods

- ``StoredPayPalPaymentMethodModel``
- ``StoredACHDirectDebitPaymentMethodModel``
- ``StoredBLIKPaymentMethodModel``
- ``StoredCashAppPayPaymentMethodModel``
- ``StoredTwintPaymentMethodModel``
- ``StoredGenericPaymentMethodModel``
- ``StoredPayByBankUSPaymentMethodModel``
- ``StoredPayToPaymentMethodModel``

## Payment Method Details

- ``CardDetails``
- ``KCPDetails``
- ``ACHDirectDebitDetails``
- ``AffirmDetails``
- ``ApplePayDetails``
- ``AtomeDetails``
- ``BACSDirectDebitDetails``
- ``BasicPersonalInfoFormDetails``
- ``BLIKDetails``
- ``BoletoDetails``
- ``CashAppPayDetails``
- ``DokuDetails``
- ``DotpayDetails``
- ``EPSDetails``
- ``EntercashDetails``
- ``GiftCardDetails``
- ``GenericPaymentDetails``
- ``IssuerListDetails``
- ``MBWayDetails``
- ``MealVoucherDetails``
- ``MOLPayDetails``
- ``OnlineBankingDetails``
- ``OnlineBankingPolandDetails``
- ``OpenBankingDetails``
- ``PayToDetails``
- ``QiwiWalletDetails``
- ``SEPADirectDebitDetails``
- ``StoredPaymentDetails``
- ``TwintDetails``
- ``UPIComponentDetails``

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
- ``AwaitActionDetails``
- ``RedirectDetails``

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
- ``AdyenFonts``
- ``FontSize``
- ``ViewStyle``
- ``TintableStyle``
- ``ContainerView``
- ``RedirectComponentStyle``

## Public Protocols

- ``Component``
- ``Details``
- ``AdditionalDetails``
- ``PaymentMethodDetails``
- ``PartialPaymentMethodDetails``
- ``OpaqueEncodable``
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
- ``AnyEncodable``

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
