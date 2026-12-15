# Adyen

Accept in-app payments with Drop-in, the all-in-one payment UI, or with payment components, one per payment method.

## Overview

> Important: This is the documentation of v6, which is in alpha. Its public API can still change. For the latest stable release, see the [v5 documentation](https://adyen.github.io/adyen-ios/5.27.0/documentation/adyen/).

Every v6 integration starts with ``Checkout``:

1. Describe your integration in a ``CheckoutConfiguration``.
2. Pass your callbacks as a ``CheckoutCallbacks`` value to ``Checkout/setup(with:configuration:callbacks:)``, together with the `/sessions` response from your server.
3. Create Drop-in with ``Checkout/createDropIn()``, or a payment component with ``Checkout/createPaymentComponent(for:)``, and present its view controller.
4. Receive the result in `onComplete` or `onFailure`.

If your server makes the `/payments` call and you only need the SDK to handle the returned action, use ``Checkout/setup(configuration:callbacks:)`` with ``ActionOnlyCheckoutCallbacks`` instead.

## Topics

### Essentials

- <doc:Installation>
- <doc:DropIn>
- <doc:Components>

### Payment method features

- <doc:AddressLookup>

### Customization

- <doc:Customization>
- <doc:Localization>

### API Reference

- <doc:API-Reference>

### Resources

- <doc:Support>
- <doc:Contributing>
- <doc:License>
