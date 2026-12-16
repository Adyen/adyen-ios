# Address Lookup

Let shoppers search for their billing address with your own address service.

## Overview

With address lookup, the card component shows a search field for the billing address. You search your own or a third-party address service, such as MapKit, for the search term the shopper enters, and return the matches.

Set the billing address mode of ``CardConfiguration`` to ``BillingAddressMode/lookup(hideForCardBrands:)``, and add ``AddressCallbacks`` to the additional callbacks block of ``CheckoutCallbacks``:

```swift
let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey
) {
    CardConfiguration()
        .billingAddressMode(.lookup())
}

let callbacks = CheckoutCallbacks(
    onComplete: { result in
        // Handle the `CheckoutResult` here.
    },
    onFailure: { error in
        // Handle the `CheckoutError` here.
    }
) {
    AddressCallbacks(onAddressLookup: { searchTerm in
        // Search your address service for `searchTerm` and return the matches.
        return []
    })
    .onAddressSelected { result in
        // Optionally fetch the complete address for `result` from your address service.
        return result.postalAddress
    }
}
```

- The lookup closure receives the search term and returns ``AddressLookupResult`` values.
- The optional ``AddressCallbacks/onAddressSelected(_:)`` closure receives the selected result and returns a complete ``PostalAddress``, or throws. Without it, the result's postal address is used as is.
- Both closures start on the main actor. Await your address service instead of doing slow synchronous work in them.
- When the card configuration uses lookup and ``CheckoutCallbacks`` has no ``AddressCallbacks``, ``Checkout/setup(with:configuration:callbacks:)`` throws a ``CheckoutError`` with the ``CheckoutError/Code/invalidConfiguration`` code.
