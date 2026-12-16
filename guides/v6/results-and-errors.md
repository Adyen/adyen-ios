# Results and errors

Use completion callbacks to show the payment outcome and failure callbacks to handle SDK errors. Session checkout returns `CheckoutResult`. Action-only checkout returns `AdvancedCheckoutResult` after your additional-details handler supplies a result code. Both flows report SDK failures through `CheckoutError`.

## Imports

Result and error types belong to `Adyen`. Callback containers and checkout entry points belong to `AdyenCheckout`. The action-only example also uses `Action` from `Adyen` and UIKit presentation:

```swift
import Adyen
import AdyenCheckout
import UIKit
```

## Session results

Provide `onComplete` and `onFailure` when constructing `CheckoutCallbacks`:

```swift
let callbacks = CheckoutCallbacks(
    onComplete: { result in
        // Handle the `CheckoutResult` here, based on `result.resultCode`.
        // Send `result.sessionId` and `result.sessionResult` to your server to confirm the outcome.
    },
    onFailure: { error in
        // Handle the `CheckoutError` here.
    }
)
```

Pass these callbacks to the session-based `Checkout.setup(with:configuration:callbacks:)`. See [session setup](card-session-flow.md).

| `CheckoutResult` property | Use |
| --- | --- |
| `resultCode` | A `CheckoutResultCode` describing the payment outcome. |
| `sessionId` | The session identifier. |
| `sessionResult` | An optional encoded value your server can use to retrieve the payment outcome. |

When `sessionResult` is non-`nil`, send it and `sessionId` to your server. Your server passes the encoded value as the `sessionResult` query parameter to `/sessions/{sessionId}`. Keep this server request separate from the UI callback.

## Result codes

`CheckoutResultCode` is a `RawRepresentable` struct with static properties, not an enum, so Adyen can add result codes without breaking your code. A result code the SDK doesn't know keeps the server value in `rawValue`. Always include `default` in a `switch`.

| Static property | Server value | Meaning |
| --- | --- | --- |
| `.authorised` | `Authorised` | The payment is authorised. |
| `.refused` | `Refused` | The payment is refused. |
| `.pending` | `Pending` | The outcome is not yet final. |
| `.received` | `Received` | The payment request is received. |
| `.cancelled` | `Cancelled` | The payment is cancelled. |
| `.error` | `Error` | An error result is returned. |
| `.authenticationFinished` | `AuthenticationFinished` | Authentication finished. |
| `.authenticationNotRequired` | `AuthenticationNotRequired` | Authentication is not required. |
| `.redirectShopper` | `RedirectShopper` | The shopper is redirected. |
| `.identifyShopper` | `IdentifyShopper` | Shopper identification is requested. |
| `.challengeShopper` | `ChallengeShopper` | A shopper challenge is requested. |
| `.presentToShopper` | `PresentToShopper` | Payment instructions or a document are presented. |

Do not equate callback completion with authorisation. For example, closing a voucher or a BACS mandate in Drop-in completes the UI flow with the session's result code, typically `.presentToShopper`.

`.cancelled` on a `CheckoutResultCode` is a payment result. `.cancelled` on `CheckoutError.Code` is an SDK-reported cancellation.

## Checkout errors

`CheckoutError` conforms to `Error` and `LocalizedError`. It contains:

- `code`: a `CheckoutError.Code` for programmatic handling.
- `message`: an optional human-readable description, also exposed through `errorDescription`.
- `underlyingError`: the original error, when one is available.

Catch thrown errors from configuration, setup and component creation as well as handling `onFailure`. A refused payment delivered to `onComplete` is not an SDK failure.

### Error codes and triggers

| Code | When it is raised in this release |
| --- | --- |
| `.generic` | A component, action or runtime failure does not match a more specific error mapping. |
| `.invalidClientKey` | Client-key format validation fails, or decoding the public-key response indicates that the key was not found in the selected environment. |
| `.invalidLocale` | Not reported by the SDK in this release. |
| `.invalidCurrencyCode` | Not reported by the SDK in this release. An invalid Apple Pay currency code uses `.invalidConfiguration`. |
| `.invalidAmountValue` | Not reported by the SDK in this release. An invalid Apple Pay total uses `.invalidConfiguration`. |
| `.sessionSetupFailure` | Session establishment fails with an error that has no more specific mapping. Network errors during session setup still map to `.httpError`. |
| `.cancelled` | A component or action reports cancellation, or the shopper cancels Drop-in. See the distinctions below. |
| `.httpError` | A URL-loading or API error occurs. Checkout context setup also uses this as its fallback code when fetching setup data fails. |
| `.paymentMethodFailure` | The payment method isn't in the checkout's payment methods, the regular method is unsupported, an issuer list is empty, or Apple Pay cannot be used or supplies an invalid token. Drop-in creation also uses this when no supported methods can be assembled, or as its fallback for unmapped creation errors. |
| `.invalidConfiguration` | Apple Pay payment-request validation fails, required Apple Pay configuration is missing, or card address lookup is enabled without `AddressCallbacks`. |
| `.cardScannerFailure` | Identifies a card scanner failure. Not reported by the SDK in this release. |

`CheckoutError.Code` is an open-ended `RawRepresentable` struct with static constants, not an enum. Always include `default` in a switch:

```swift
switch error.code {
case .cancelled:
    // The shopper cancelled. Dismiss your payment UI.
    break
case .invalidClientKey, .invalidConfiguration:
    // Check your client key and checkout configuration.
    break
default:
    // Show a payment error to the shopper.
    break
}
```

Here, `error` is a `CheckoutError`. Do not expose raw diagnostic messages as your only shopper-facing copy.

## Cancellation and dismissal

- Cancelling the Apple Pay sheet before authorisation calls `onFailure` with `.cancelled`.
- Closing Drop-in through its SDK UI, for example with the Cancel button of the payment method list or the preselected payment method screen, dismisses Drop-in and then calls `onFailure` with `.cancelled`. Cancelling a payment component inside Drop-in can instead return to payment-method selection without ending checkout.
- Closing a redirect browser or cancelling the Twint app chooser reports `.cancelled`. In Drop-in, action cancellation also closes Drop-in, and `onFailure` is called after Drop-in is dismissed.
- Closing a voucher or BACS mandate in Drop-in is an exception: it calls `onComplete` with the session's result code.
- A 3DS2 challenge cancellation can be sent as additional details to the server. It is not always an immediate `.cancelled` SDK error.

Standalone components and action-only checkout do not add a general Cancel button or navigation container. Dismissing a view controller yourself is not a public SDK cancellation API. Handle your own Cancel button and dismissal state in your app; do not assume a UIKit `dismiss` call triggers `onFailure`.

## Check data before submission

Add `.onBeforeSubmit` to session callbacks when you need to validate or update shopper data before the SDK submits it. The handler is asynchronous and non-throwing.

`BeforeSubmitData` exposes four mutable optional fields: `billingAddress`, `deliveryAddress`, `shopperName` and `shopperEmail`. Return one of these `BeforeSubmitResult` cases:

- `.proceed(data:sessionData:)`: continue with the supplied data. Pass `nil` for `sessionData` if the session is unchanged.
- `.abort`: stop this submission and reset the attempt so the shopper can submit again. It does not invoke `onComplete` or `onFailure`.

Setting a field to `nil` preserves the value collected by the component; it does not clear that value.

For example, require an email, update your session through your server, and use the returned session data:

```swift
let callbacks = CheckoutCallbacks(
    onComplete: { result in
        // Handle the `CheckoutResult` here.
    },
    onFailure: { error in
        // Handle the `CheckoutError` here.
    }
)
.onBeforeSubmit { data in
    guard let email = data.shopperEmail?
        .trimmingCharacters(in: .whitespacesAndNewlines),
        !email.isEmpty else {
        // Ask the shopper to enter an email address.
        return .abort
    }
    var updatedData = data
    updatedData.shopperEmail = email

    // Send `updatedData` to your server, which updates the session with a PATCH request.
    // Return the `sessionData` from the response. If the request fails, return `.abort`.
    return .proceed(data: updatedData, sessionData: sessionData)
}
```

Your server performs the session `PATCH` and returns its `sessionData` string. The SDK refreshes its session state with that value before submitting the updated shopper data. A failure during this SDK refresh is reported through `onFailure`.

The callback modifier returns a copy. Retain or pass the returned callbacks, not the original value.

## Action-only results

Use `Checkout.setup(configuration:callbacks:)` to create an `ActionOnlyCheckout` for an action supplied by your server. There is no public advanced payment-component flow in this release.

`onAdditionalDetails` receives `ActionComponentData` with `details` and optional `paymentData`. Send these to your server for `/payments/details`. The handler is asynchronous but cannot throw, so catch server failures inside it.

`AdditionalDetailsResult` has only `.completion(resultCode: String)`. The SDK converts that string to `CheckoutResultCode` and calls the optional `.onComplete` handler with `AdvancedCheckoutResult`. This result contains only `resultCode`, not session identifiers or session results.

```swift
let callbacks = ActionOnlyCheckoutCallbacks(
    onAdditionalDetails: { data in
        // Send `data` to your server, which makes a /payments/details request.
        // Return the `resultCode` from the response.
        // If the request fails, return `.completion(resultCode: "Error")`.
        return .completion(resultCode: resultCode)
    },
    onFailure: { error in
        // Handle the `CheckoutError` here.
    }
)
.onAction { [weak self] _, actionViewController in
    self?.present(actionViewController, animated: true)
}
.onComplete { result in
    // Handle the `AdvancedCheckoutResult` here.
}

let actionCheckout = try await Checkout.setup(
    configuration: configuration,
    callbacks: callbacks
)
self.actionCheckout = actionCheckout
actionCheckout.handle(action: action)
```

In this example, `configuration` is a `CheckoutConfiguration`, and `action` is an `Action` decoded from your server response. Retain `actionCheckout` while the action runs.

Returning `"Error"` after a failed server call leads to `onComplete` with `.error`, not `onFailure`. Use `onFailure` for SDK action failures. The completion callback described here depends on the action providing additional details; do not assume dismissing an arbitrary action view controller produces a result.

## Next steps

- [Checkout foundations](README.md)
- [Card session flow](card-session-flow.md)
- [Payment methods](payment-methods.md)
- [Drop-in](drop-in.md)
- [Migration notes](../../MIGRATION.md)
