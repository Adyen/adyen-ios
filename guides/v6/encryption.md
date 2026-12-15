# Encrypt payment details

Use `CheckoutEncryptor` when you collect card or bank details in your own UI. Encrypt the fields in your app, send the encrypted values to your server, then include them in your server's `/payments` request. The SDK's [card component](card.md) already handles encryption, so you do not need these calls when you use that component.

## Imports

The encryption API is in `AdyenEncryption`. You do not need `Checkout.setup` to use it:

```swift
import AdyenEncryption
```

## Get the public key

Get your client-side encryption public key from your API credential in the Customer Area. Use the key for the environment in which you process payments.

`CheckoutEncryptor` expects a 2048-bit RSA key in `Exponent|Modulus` format:

- The exponent is exactly 5 uppercase hexadecimal characters.
- A literal `|` separates the parts.
- The modulus is exactly 512 uppercase hexadecimal characters.
- There must be no whitespace or other characters before or after the key.

Pass the full key, not a PEM certificate, JSON Web Key or client key. A correctly formatted key must also be parseable as an RSA key.

The encryption public key is different from the `clientKey` passed to `CheckoutConfiguration`. A [client key](https://docs.adyen.com/development-resources/client-side-authentication) identifies your API credential for client-side SDK requests and starts with `test_` or `live_`. It is not the RSA key accepted by `CheckoutEncryptor`. Your server uses its API key to authenticate `/payments`; never put that API key in your app.

In the examples below, `publicKey` is your full encryption public key.

## Encrypt card details

Create a `CheckoutCard` from the strings you collected and validated:

```swift
let card = CheckoutCard(
    number: "4111111111111111",
    securityCode: "737",
    expiryMonth: "03",
    expiryYear: "2030"
)

let encryptedCard = try CheckoutEncryptor.encrypt(
    card: card,
    publicKey: publicKey
)
```

The example uses test card details. Do not use hard-coded card details in your production integration.

`encrypt(card:publicKey:)` encrypts each non-`nil` field separately. It returns a `CheckoutEncryptedCard` with these optional `String` properties:

| Property | Send in `/payments` as |
| --- | --- |
| `number` | `paymentMethod.encryptedCardNumber` |
| `securityCode` | `paymentMethod.encryptedSecurityCode` |
| `expiryMonth` | `paymentMethod.encryptedExpiryMonth` |
| `expiryYear` | `paymentMethod.encryptedExpiryYear` |

Each result is `nil` when the corresponding input is `nil`. You can encrypt a partial card, for example only a security code. If all four fields are `nil`, the call throws an error with code `.invalidCard`.

Send the encrypted strings unchanged to your server. Map them to the field names above, rather than sending the `CheckoutEncryptedCard` property names as your `/payments` JSON keys.

## Encrypt one field

Use `encrypt(field:value:publicKey:)` when you need one encrypted value:

```swift
let encryptedBankAccountNumber = try CheckoutEncryptor.encrypt(
    field: .bankAccountNumber,
    value: bankAccountNumber,
    publicKey: publicKey
)
```

`CheckoutEncryptor.Field` is a `Hashable` struct with these public static members:

| Field | Value to encrypt | Field inside `/payments` `paymentMethod` |
| --- | --- | --- |
| `.cardNumber` | Card number | `encryptedCardNumber` |
| `.securityCode` | Card security code | `encryptedSecurityCode` |
| `.expiryMonth` | Expiry month | `encryptedExpiryMonth` |
| `.expiryYear` | Expiry year | `encryptedExpiryYear` |
| `.kcpPassword` | First two digits of the card password for Korean cards (KCP) | `encryptedPassword` |
| `.bankAccountNumber` | Bank account number | `encryptedBankAccountNumber` |
| `.bankRoutingNumber` | Bank routing number | `encryptedBankLocationId` |

The selected field determines the value's name inside the encrypted payload. Use the matching field for each value. In particular, the routing number result is sent as `encryptedBankLocationId`, not `encryptedBankRoutingNumber`.

## Validate before encryption

Encryption does not validate or normalize field values. This applies to both encryption methods. Empty and non-numeric strings are encrypted as supplied. `.invalidCard` means that all card fields are `nil`, not that a card failed validation.

For card expiry, supply a two-digit month (`01` through `12`) and a four-digit year, for example `03` and `2030`. This matches the separate values produced by the SDK's card form. Do not send the combined `MM/YY` input as either field. The encryptor does not pad months, expand two-digit years or check whether the card has expired.

Your own UI must validate required fields, card number, security code, expiry and any bank details before encrypting. Only submit after validation succeeds.

## Handle encryption errors

Both methods throw `CheckoutEncryptor.Error`. Inspect its `code`:

| Code | Meaning |
| --- | --- |
| `.invalidCard` | All four fields of `CheckoutCard` are `nil`. Only the card method throws this code. |
| `.invalidPublicKey` | The key does not match the required format or cannot be parsed. |
| `.encryptionFailed` | Payload creation or encryption failed for another reason. |

The error exposes an optional human-readable `message` and an optional `underlyingError`. Its `errorDescription` returns `message`. Use `code` for decisions instead of matching message text.

`CheckoutEncryptor.Error.Code` is an open-ended `RawRepresentable`, `Hashable` struct. Include a `default` branch to handle future codes:

```swift
do {
    let encryptedSecurityCode = try CheckoutEncryptor.encrypt(
        field: .securityCode,
        value: securityCode,
        publicKey: publicKey
    )
    // Send `encryptedSecurityCode` to your server.
} catch let error as CheckoutEncryptor.Error {
    switch error.code {
    case .invalidCard:
        // Ask the shopper to enter their card details.
        break
    case .invalidPublicKey:
        // Check the public key you pass to the SDK.
        break
    case .encryptionFailed:
        // Handle the encryption failure here.
        break
    default:
        // Handle other errors here.
        break
    }
}
```

Do not submit a payment when encryption fails.

## Protect raw details

- Never log or store raw card data, security codes or card passwords.
- Keep raw values only as long as needed to validate and encrypt them.
- Exclude sensitive input from analytics, crash reports and debugging output.
- Send encrypted fields, not raw card or bank details, to your server over HTTPS.
- Encryption does not remove your app's PCI DSS responsibilities. Review the [PCI DSS compliance guide](https://docs.adyen.com/development-resources/pci-dss-compliance-guide).

For API replacements and changed validation behavior, see [Encryption in the migration guide](../../MIGRATION.md#encryption).

## Next steps

- [Use the SDK's card UI](card.md).
- [Integrate the card session flow](card-session-flow.md).
- [Handle checkout results and errors](results-and-errors.md).
