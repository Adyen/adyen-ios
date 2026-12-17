# ``AdyenTwint``

Accept Twint payments through the Twint app.

## Overview

When the shopper pays with Twint, the SDK opens a Twint app installed on the device. When more than one Twint app is installed, it shows an app chooser. After the shopper returns to your app, the SDK checks the result of the payment.

Drop-in shows Twint when the session includes it. To create a payment component, pass the Twint payment method of the checkout to `createPaymentComponent(for:)`:

```swift
guard let twint = checkout.paymentMethods.regular.first(where: { $0.type == .twint }),
      checkout.isPaymentMethodAvailable(for: twint) else { return }

let component = try checkout.createPaymentComponent(for: twint)
present(component.viewController, animated: true)
```

Twint can't be tested on a simulator. Use a physical device with a Twint app installed.

### Configure the app switch

Add `TwintActionConfiguration` to `CheckoutConfiguration` before you set up checkout:

```swift
let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey
) {
    TwintActionConfiguration(callbackAppScheme: "your-app")
        .maxIssuerNumber(39)
}
```

Then configure your app:

1. Register `your-app` in the URL types of your app (`CFBundleURLTypes` in `Info.plist`). Pass only the scheme to `callbackAppScheme`, not `your-app://` or a full URL.
2. Add `twint-issuer1` through `twint-issuer39`, and `twint-extended`, to `LSApplicationQueriesSchemes` in `Info.plist`. Without them, the Twint SDK can't find the installed Twint apps.
3. Set `maxIssuerNumber(_:)` to the highest issuer number you list.
4. Forward the URLs your app receives to `Checkout.handleReturn(url:)`:

```swift
func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
    Checkout.handleReturn(url: url)
}
```

For more details, see [Twint](https://github.com/Adyen/adyen-ios/blob/6.0.0-alpha.2/guides/v6/payment-methods.md#twint).
