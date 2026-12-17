# Customization

Match the appearance and the texts of Drop-in and payment components to your app.

## Styling

Drop-in, payment components and actions use the ``CheckoutTheme`` set on ``CheckoutConfiguration``. Pass only the colors you want to change to ``CheckoutColors``:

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

Fonts and corner radius are not configurable yet. For all color tokens, see the [theme guide](https://github.com/Adyen/adyen-ios/blob/6.0.0-alpha.2/guides/v6/theme.md).

## Localization

To override strings, see <doc:Localization>.
