# Installation

Add the SDK to your app with Swift Package Manager.

## Minimum requirements

- iOS 16.0
- Xcode 15.0
- Swift 5.9

## Swift Package Manager

1. Follow Apple's [Adding Package Dependencies to Your App](https://developer.apple.com/documentation/xcode/adding_package_dependencies_to_your_app) guide on how to add a Swift Package dependency.
2. Use `https://github.com/Adyen/adyen-ios` as the repository URL.
3. Specify the version to be at least `6.0.0-alpha.1`.

Add `AdyenCheckout`, the v6 entry point. It includes `Adyen`, `AdyenUI`, `AdyenCard`, `AdyenComponents`, `AdyenActions`, `AdyenDropIn`, `AdyenSession`, `AdyenEncryption` and `AdyenTwint`. Add these products separately when you need them:

- `AdyenWeChatPay`: WeChat Pay.
- `AdyenCashAppPay`: Cash App Pay.
- `AdyenDelegatedAuthentication`: delegated authentication support for 3D Secure 2.
- `AdyenSwiftUI`: helpers for SwiftUI apps.

`AdyenCard` includes `AdyenCardScanner`. To use only client-side encryption, add `AdyenEncryption` on its own.

> Note: `AdyenWeChatPay` and `AdyenWeChatPayInternal` don't support simulators and can only be tested on a real device.

## Imports

`AdyenCheckout` doesn't re-export the modules it includes, so import every module whose types you use:

| Module | Types you use from it |
| --- | --- |
| `AdyenCheckout` | ``Checkout``, ``CheckoutConfiguration``, ``CheckoutCallbacks``, ``ActionOnlyCheckoutCallbacks``, ``CheckoutPaymentComponent``, ``CheckoutDropInComponent``, ``PaymentMethod`` |
| `Adyen` | ``Environment``, ``SessionResponse``, ``PaymentMethodType``, ``CheckoutResult``, ``CheckoutError``, ``Action``, ``AddressCallbacks``, ``CheckoutLocalizationProvider`` |
| `AdyenCard` | ``CardConfiguration``, ``CardCallbacks``, ``BillingAddressMode`` |
| `AdyenComponents` | ``ApplePayConfiguration``, ``ApplePayCallbacks``, ``ACHDirectDebitConfiguration`` |
| `AdyenActions` | ``AuthenticationConfiguration``, ``TwintActionConfiguration`` |
| `AdyenDropIn` | ``DropInConfiguration`` |
| `AdyenUI` | ``CheckoutTheme``, ``CheckoutColors`` |
| `AdyenEncryption` | ``CheckoutEncryptor``, ``CheckoutCard`` |

## CocoaPods

> Important: CocoaPods is no longer supported. `5.27.0` is the last v5 version and `6.0.0-alpha.1` the last v6 version available on CocoaPods. Use Swift Package Manager to get newer versions.
