# ``Checkout``

A checkout that creates payment components and handles payment actions.

## Overview

Use ``Checkout`` to set up and retain a checkout instance. Pass `CheckoutCallbacks` and a session response to create a `Checkout`, or `ActionOnlyCheckoutCallbacks` to create an `ActionOnlyCheckout`. The two types expose the operations for their integration and own their core directly.

### Payment method selection

Inspect ``Checkout/paymentMethods`` to access the regular and stored payment methods returned for the session, then pass a selected entry to ``Checkout/isPaymentMethodAvailable(for:)`` or ``Checkout/createPaymentComponent(for:)``.

Each payment method is identified by an opaque ``PaymentMethod/id`` rather than its type alone. For regular payment methods, this identifier is generated when the checkout is created and stays stable for the lifetime of that ``Checkout`` instance, but differs across instances; for stored payment methods, it matches the backend identifier. Treat `id` as opaque and pass entries back to the same ``Checkout`` instance that returned them.

Lookup matches only by `id`. Passing an entry whose `id` is not found in this checkout (such as an entry from another ``Checkout`` instance) causes ``Checkout/isPaymentMethodAvailable(for:)`` to return `false` and ``Checkout/createPaymentComponent(for:)`` to throw `CheckoutError` with code `.paymentMethodFailure` ("not found"). Gift cards resolve by `id` but are not yet supported in ``Checkout``: ``Checkout/isPaymentMethodAvailable(for:)`` returns `false` and ``Checkout/createPaymentComponent(for:)`` throws `CheckoutError` with code `.paymentMethodFailure`.

```swift
// Pick a regular payment method by type.
if let ideal = checkout.paymentMethods.regular.first(where: { $0.type == .ideal }),
   checkout.isPaymentMethodAvailable(for: ideal) {
    let component = try checkout.createPaymentComponent(for: ideal)
}

// Pick a debit or credit card entry when split card funding sources are enabled.
let cards = checkout.paymentMethods.regular.compactMap { $0 as? CardPaymentMethod }
if let debitCard = cards.first(where: { $0.fundingSource == "debit" }),
   checkout.isPaymentMethodAvailable(for: debitCard) {
    let component = try checkout.createPaymentComponent(for: debitCard)
}

// Pick a stored card payment method.
let storedCards = checkout.paymentMethods.stored.compactMap { $0 as? StoredCardPaymentMethod }
if let storedCard = storedCards.first,
   checkout.isPaymentMethodAvailable(for: storedCard) {
    let component = try checkout.createPaymentComponent(for: storedCard)
}
```

## Topics

### Setting up a checkout

- ``setup(with:configuration:callbacks:)``
- ``setup(configuration:callbacks:)``
- ``ActionOnlyCheckout``

### Payment method selection

- ``Checkout/paymentMethods``
- ``Checkout/isPaymentMethodAvailable(for:)``
- ``Checkout/createPaymentComponent(for:)``
- ``PaymentMethods``
- ``PaymentMethod``
- ``RegularPaymentMethod``
- ``StoredPaymentMethod``
- ``CardPaymentMethod``
- ``StoredCardPaymentMethod``

### Callbacks

- ``CheckoutCallbacks``
- ``ActionOnlyCheckoutCallbacks``

### Configuration

- ``CheckoutConfiguration``
- ``CheckoutConfigurationBuilder``

### Components

- ``CheckoutPaymentComponent``

### Logging

- ``setLogLevel(_:)``
