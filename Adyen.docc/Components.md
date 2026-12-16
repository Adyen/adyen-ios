# Components

Integrate individual payment methods and build your own payment method selection.

## Overview

A payment component collects the details of one payment method and makes the payment through the session. You create components from ``Checkout``, and they report the result through the ``CheckoutCallbacks`` you pass to it.

### Set up checkout

Add the configurations of the payment methods you support to ``CheckoutConfiguration``, and set up checkout with the `/sessions` response from your server:

```swift
let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey
) {
    CardConfiguration()
        .showCardholderName(true)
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

### Create a payment component

``Checkout/paymentMethods`` contains the regular and stored payment methods of the session. Select one, check that it can be used with ``Checkout/isPaymentMethodAvailable(for:)``, and pass it to ``Checkout/createPaymentComponent(for:)``:

```swift
guard let card = checkout.paymentMethods.regular.first(where: { $0.type == .scheme }),
      checkout.isPaymentMethodAvailable(for: card) else { return }

let component = try checkout.createPaymentComponent(for: card)
present(component.viewController, animated: true)
```

Keep references to the checkout and to the ``CheckoutPaymentComponent`` while the payment is in progress. Only pass payment methods taken from the same ``Checkout``, because the ``PaymentMethod/id`` of a regular payment method is generated for each checkout.

To read card details, cast a payment method to ``CardPaymentMethod`` or ``StoredCardPaymentMethod``.

### Use your own submit button

Set ``CheckoutConfiguration/showsSubmitButton(_:)`` to `false` and call ``CheckoutPaymentComponent/submit()`` when the shopper taps your button.

### Actions

When the payment needs an action, such as a redirect or a 3D Secure 2 challenge, the SDK handles it. By default, it presents the action on the component that started the payment. To present it yourself, use ``CheckoutCallbacks/onAction(_:)``. Forward the URLs your app receives to ``Checkout/handleReturn(url:)``.

For more details, see the guides for [cards](https://github.com/Adyen/adyen-ios/blob/6.0.0-alpha.1/guides/v6/card.md), [Apple Pay](https://github.com/Adyen/adyen-ios/blob/6.0.0-alpha.1/guides/v6/apple-pay.md) and [other payment methods](https://github.com/Adyen/adyen-ios/blob/6.0.0-alpha.1/guides/v6/payment-methods.md).
