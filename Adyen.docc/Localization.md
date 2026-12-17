# Localization

Override the texts of the checkout UI, or add languages the SDK doesn't include.

## Overview

The SDK includes translations for 32 languages. You can override selected strings in code with a ``CheckoutLocalizationProvider``, or with your app's `Localizable` strings table.

The SDK looks up each string in this order:

1. A nonempty string from your ``CheckoutLocalizationProvider``, if you set one.
2. Your app's `Localizable` table.
3. The SDK's translation, using the normal bundle localization.
4. The SDK's English (`en-US`) translation.

The SDK uses Foundation's bundle localization, so the language follows the localizations your app supports. You can't force a locale, choose another strings table or change the key separator.

## Override strings in code

Implement ``CheckoutLocalizationProvider`` and return `nil` for the strings and languages you don't override:

```swift
struct AppLocalizationProvider: CheckoutLocalizationProvider {
    func localizedString(_ key: CheckoutLocalizationKey, locale: Locale) -> String? {
        guard locale.language.languageCode?.identifier == "en" else {
            return nil
        }

        switch key {
        case .cardNumber:
            return "Card number"
        case .cardSecurityCodeLabel:
            return "CVC / CVV"
        default:
            return nil
        }
    }
}
```

Set the provider on ``CheckoutConfiguration`` before you set up checkout:

```swift
let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey
) {
    CardConfiguration()
}
.localizationProvider(AppLocalizationProvider())
```

``CheckoutLocalizationKey`` is a struct, so always include a `default` case when you switch over it. Keep format placeholders such as `%@` in your strings.

## Override strings in your strings table

Add the SDK keys to your app's `Localizable.strings` or `Localizable.xcstrings`, for example:

```text
"adyen.card.numberItem.title" = "Card number";
"adyen_checkout_card_security_code_label" = "CVC / CVV";
```

Copy the exact keys from the [SDK's English strings](https://github.com/Adyen/adyen-ios/blob/6.0.0-alpha.2/Adyen/Assets/en-US.lproj/Localizable.strings). Some keys use dots and others underscores, so don't derive them from the ``CheckoutLocalizationKey`` member names.

## Add a language

Add the language to your app's localizations, and translate all SDK keys your integration uses in your app's `Localizable` table. Missing translations fall back to another SDK language, such as English.

## Amounts

Amounts are formatted for the device's current locale, not for the language of your overrides.

For more details and the list of included languages, see the [localization guide](https://github.com/Adyen/adyen-ios/blob/6.0.0-alpha.2/guides/v6/localization.md).
