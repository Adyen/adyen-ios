# Localization

The SDK includes translations for its checkout UI. You can override selected strings with a `CheckoutLocalizationProvider`, or supply translations in your app bundle. This guide describes localization in 6.0.0-alpha.2.

## Language selection

The SDK uses Foundation's normal bundle localization lookup. Your app's translations are resolved by `Bundle.main`, using the language selected for your app and the localizations your app supports. SDK translations are resolved by the SDK resource bundle using its available localizations. The SDK does not explicitly select a language from `Bundle.main.preferredLocalizations`.

The lookup order is:

1. A nonempty string from your `CheckoutLocalizationProvider`, if configured.
2. Your app's `Localizable` table.
3. The SDK's `Localizable` table, using normal bundle localization.
4. The SDK's English (`en-US`) translation.
5. The localization key itself, if no translation exists.

The provider receives `Locale.current`. This locale is not necessarily the same as the language Foundation selects for a bundle. Returning an override does not change the app's language or locale.

There is no public checkout configuration modifier for forcing a locale, choosing a different strings table or changing the key separator.

## Supported locales

The SDK ships these 32 localizations in `Adyen/Assets`:

| Locale | Language |
| --- | --- |
| `ar` | Arabic |
| `bg-BG` | Bulgarian |
| `ca-ES` | Catalan |
| `cs-CZ` | Czech |
| `da-DK` | Danish |
| `de-DE` | German |
| `el-GR` | Greek |
| `en-US` | English |
| `es-ES` | Spanish |
| `et-EE` | Estonian |
| `fi` | Finnish |
| `fr-FR` | French |
| `hr-HR` | Croatian |
| `hu-HU` | Hungarian |
| `is-IS` | Icelandic |
| `it-IT` | Italian |
| `ja-JP` | Japanese |
| `ko` | Korean |
| `lt-LT` | Lithuanian |
| `lv-LV` | Latvian |
| `nb-NO` | Norwegian Bokmål |
| `nl-NL` | Dutch |
| `pl-PL` | Polish |
| `pt-BR` | Portuguese (Brazil) |
| `pt-PT` | Portuguese (Portugal) |
| `ro-RO` | Romanian |
| `ru-RU` | Russian |
| `sk-SK` | Slovak |
| `sl-SI` | Slovenian |
| `sv-SE` | Swedish |
| `zh-CN` | Chinese (Simplified) |
| `zh-TW` | Chinese (Traditional) |

## Override selected strings

Import the modules used in this example:

```swift
import Foundation
import Adyen
import AdyenCard
import AdyenCheckout
```

Implement `CheckoutLocalizationProvider`. Return `nil` for strings and languages you do not want to override:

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

Attach the provider before calling `Checkout.setup`:

```swift
let configuration = try CheckoutConfiguration(
    environment: .test,
    clientKey: clientKey
) {
    CardConfiguration()
}
.localizationProvider(AppLocalizationProvider())
```

The modifier returns a copy. Use that returned configuration for your checkout. The provider applies to payment components, Drop-in and action handling created by that checkout. An empty provider string also falls through to bundle lookup.

### Localization keys

`CheckoutLocalizationKey` is a `Hashable` struct, not an enum. Compare it with its static members and always include a `default` branch when switching. Future versions can add keys.

The main groups cover general controls, the country picker, card labels and validation messages, installments, Drop-in payment lists and stored payment management, await actions, issuer lists, MB WAY and BLIK. For the complete public catalog, see the [API reference](https://adyen.github.io/adyen-ios/6.0.0-alpha.2/documentation/adyen/checkoutlocalizationkey/).

Keep format placeholders such as `%@` in translated strings that include dynamic values. The SDK substitutes those values after resolving the translation.

## Use your app's strings

For bundle-based overrides, add the exact SDK keys to your app's `Localizable.strings` or `Localizable.xcstrings`. Include the file in your app target and add translations for the languages your app supports. No localization provider is required.

For example, an English `Localizable.strings` can contain:

```text
"adyen.card.numberItem.title" = "Card number";
"adyen_checkout_card_security_code_label" = "CVC / CVV";
"adyen_checkout_card_store_details_label" = "Remember this card";
```

Both dotted `adyen.*` keys and underscore-separated `adyen_checkout_*` keys are used. Copy the exact keys from the [SDK's English strings](../../Adyen/Assets/en-US.lproj/Localizable.strings). Do not derive bundle keys from the Swift member names or replace all dots with underscores.

Your app's translations take precedence over SDK translations. A provider override takes precedence over both. Missing or empty bundle translations continue through the fallback chain.

### Add a language

Add the language to your app's localizations and translate the SDK keys in your app's `Localizable` table. Use the [English strings file](../../Adyen/Assets/en-US.lproj/Localizable.strings) as the complete bundle-key inventory. This covers strings beyond the public provider catalog.

For a language the SDK does not ship, translate all strings used by your integration. Missing translations can fall back to another SDK language, including English. A provider is intended for selective overrides, not a complete new language.

### Update existing overrides

Use the current keys when upgrading. For example, the security code label uses `cardSecurityCodeLabel` in a provider and `adyen_checkout_card_security_code_label` in a strings file. The card save-details toggle uses `cardStoreDetailsLabel` and `adyen_checkout_card_store_details_label`. Other components can use `storeDetailsLabel` and `adyen_checkout_store_details_label` instead.

See the migration sections for [renamed keys](../../MIGRATION.md#renamed-localization-keys), [removed keys](../../MIGRATION.md#removed-localization-keys), [store payment method strings](../../MIGRATION.md#store-payment-method-strings) and [await action strings](../../MIGRATION.md#await-action-screen).

## Amounts and dates

Currency amounts use locale-aware number formatting. By default, they follow the device's current locale, not the language of a provider override. The currency and its minor units come from the payment amount.

Dates do not all follow one locale-dependent format. Card expiry entry uses month/year (`MM/YY`). Shared vouchers display their expiration date as `dd/MM/yyyy`. Changing localized labels does not change these formats.

## Next steps

- [Set up checkout](README.md).
- [Configure the card component](card.md).
- [Customize the theme](theme.md).
