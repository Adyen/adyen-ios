# Customization

Both the Drop-in and the Components offer a number of customization options to allow you to match the appearance of your app.

## Localization

To customize strings, see: <doc:Localization>.

## Styling

Drop-in and Components use the checkout-wide ``CheckoutTheme`` configured on ``CheckoutConfiguration``.

```swift
let theme = CheckoutTheme(
    colors: CheckoutColors(primary: .systemRed)
)

let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey
) {
    DropInConfiguration()
    CardConfiguration()
}
.theme(theme)
```

For a full list of customization options can be found in the <doc:API-Reference>.
