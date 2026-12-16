# Drop-in

Show the payment methods of a session, collect the shopper's details and handle actions in one UI.

## Overview

Drop-in shows the payment methods of the session that can be used with your configuration and on the device. It presents payment forms and actions in its own navigation stack, and reports the result through the ``CheckoutCallbacks`` you pass to ``Checkout``.

### Configure and present Drop-in

Add ``DropInConfiguration`` to the ``CheckoutConfiguration``, together with the configurations of the payment methods you support, set up checkout with the `/sessions` response from your server, and present the Drop-in view controller:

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

let callbacks = CheckoutCallbacks(
    onComplete: { [weak self] result in
        self?.dropIn?.viewController.dismiss(animated: true)
        // Handle the `CheckoutResult` here.
    },
    onFailure: { [weak self] error in
        self?.dropIn?.viewController.dismiss(animated: true)
        // Handle the `CheckoutError` here.
    }
)

let checkout = try await Checkout.setup(
    with: sessionResponse,
    configuration: configuration,
    callbacks: callbacks
)
self.checkout = checkout

let dropIn = try checkout.createDropIn()
self.dropIn = dropIn
present(dropIn.viewController, animated: true)
```

Keep references to the checkout and to the ``CheckoutDropInComponent`` while Drop-in is shown. ``Checkout/createDropIn()`` throws a ``CheckoutError`` with the ``CheckoutError/Code/paymentMethodFailure`` code when none of the payment methods can be shown.

### Payment method list

- By default, Drop-in starts with the first stored payment method of the session on a preselected screen. Use ``DropInConfiguration/startWithLastStoredPaymentMethod(_:)`` to change this.
- ``DropInConfiguration/hideStoredPaymentMethods(_:)`` hides stored payment methods from the payment method list.
- When there is exactly one regular payment method Drop-in can show and no stored payment methods, Drop-in skips the list and opens that payment method directly.
- Shoppers can remove stored payment methods when the `/sessions` response allows it.
- Drop-in ignores ``CheckoutConfiguration/showsSubmitButton(_:)`` and always shows its submit buttons.

### Results and cancellation

- `onComplete` receives a ``CheckoutResult`` when the session returns a result, or when the shopper closes a voucher. Check ``CheckoutResult/resultCode`` and confirm the outcome on your server.
- When the shopper closes Drop-in, Drop-in dismisses itself and then calls `onFailure` with a ``CheckoutError`` with the ``CheckoutError/Code/cancelled`` code.
- After a payment result or another failure, dismiss Drop-in yourself, as in the example above.
- Drop-in presents actions itself, so ``CheckoutCallbacks/onAction(_:)`` is not called for them.

For more details, see the [Drop-in guide](https://github.com/Adyen/adyen-ios/blob/6.0.0-alpha.1/guides/v6/drop-in.md).
