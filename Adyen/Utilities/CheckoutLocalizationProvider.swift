//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

// Key set mirrors the Android SDK `CheckoutLocalizationKey` enum for cross-platform alignment.
// Android: https://github.com/Adyen/adyen-android/blob/main/core/src/main/java/com/adyen/checkout/core/common/localization/CheckoutLocalizationKey.kt
/// A localization key passed to ``CheckoutLocalizationProvider``.
///
/// Compare against the static members, such as `.cardNumber`, to identify which
/// string the SDK is requesting. New keys may be added in future SDK versions, so
/// always include a `default` branch when switching over values.
public struct CheckoutLocalizationKey: Hashable {

    /// The internal ``LocalizationKey`` used for SDK string resolution.
    internal let localizationKey: LocalizationKey

    internal init(localizationKey: LocalizationKey) {
        self.localizationKey = localizationKey
    }

    /// Creates a key that has no direct ``LocalizationKey`` counterpart,
    /// identified by its camelCase name within the `checkout.*` namespace.
    internal init(name: String) {
        localizationKey = LocalizationKey(key: "checkout.\(name)")
    }

    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.localizationKey.key == rhs.localizationKey.key
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(localizationKey.key)
    }
}

// swiftlint:disable identifier_name

// MARK: - General

extension CheckoutLocalizationKey {
    /// The label of cancel buttons.
    /// English default: "Cancel".
    public static let generalCancel = CheckoutLocalizationKey(localizationKey: .cancelButton)
    /// The suffix added to the titles of optional fields.
    /// English default: "(optional)".
    public static let generalOptional = CheckoutLocalizationKey(localizationKey: .fieldTitleOptional)
    /// The placeholder of search fields.
    /// English default: "Search…".
    public static let generalSearchHint = CheckoutLocalizationKey(localizationKey: .searchPlaceholder)
    /// The label of the pay button when the amount is zero.
    /// English default: "Save details".
    public static let payButtonLabelZeroAmount = CheckoutLocalizationKey(localizationKey: .payButtonLabelZeroAmount)
    /// The label of the toggle that stores the payment details for future payments.
    /// English default: "Remember for next time".
    public static let storeDetailsLabel = CheckoutLocalizationKey(localizationKey: .storeDetailsLabel)
}

// MARK: - Country picker

extension CheckoutLocalizationKey {
    /// The title of the country picker.
    /// English default: "Country or region".
    public static let countryPickerTitle = CheckoutLocalizationKey(localizationKey: .countryPickerTitle)
    /// The description of the country picker.
    /// English default: "Search and select your country/region.".
    public static let countryPickerDescription = CheckoutLocalizationKey(localizationKey: .countryPickerDescription)
}

// MARK: - Card

extension CheckoutLocalizationKey {
    /// The title of the card number field.
    /// English default: "Card number".
    public static let cardNumber = CheckoutLocalizationKey(localizationKey: .cardNumberItemTitle)
    /// The error shown when the card number is invalid.
    /// English default: "Enter a valid card number".
    public static let cardNumberInvalid = CheckoutLocalizationKey(localizationKey: .cardNumberItemInvalid)
    /// The title of the expiry date field.
    /// English default: "Expiry date".
    public static let cardExpiryDate = CheckoutLocalizationKey(localizationKey: .cardExpiryItemTitle)
    /// The hint of the expiry date field.
    /// English default: "Front of card in MM/YY format".
    public static let cardExpiryDateHint = CheckoutLocalizationKey(localizationKey: .cardExpiryDateHint)
    /// The error shown when the expiry date is invalid.
    /// English default: "Enter a valid expiry date. Front of card in MM/YY format".
    public static let cardExpiryDateInvalid = CheckoutLocalizationKey(localizationKey: .cardExpiryItemInvalid)
    /// The title of the security code field.
    /// English default: "Security code".
    public static let cardSecurityCodeLabel = CheckoutLocalizationKey(localizationKey: .cardSecurityCodeLabel)
    /// The hint of the security code field for 3-digit security codes.
    /// English default: "3 digits on back of card".
    public static let cardSecurityCodeHintThreeDigits = CheckoutLocalizationKey(localizationKey: .cardSecurityCodeHintThreeDigits)
    /// The hint of the security code field for 4-digit security codes.
    /// English default: "4 digits on front of card".
    public static let cardSecurityCodeHintFourDigits = CheckoutLocalizationKey(localizationKey: .cardSecurityCodeHintFourDigits)
    /// The error shown when a 3-digit security code is empty.
    /// English default: "Enter the security code. 3 digits on back of card".
    public static let cardSecurityCodeErrorEmptyThreeDigits = CheckoutLocalizationKey(
        localizationKey: .cardSecurityCodeErrorEmptyThreeDigits
    )
    /// The error shown when a 4-digit security code is empty.
    /// English default: "Enter the security code. 4 digits on front of card".
    public static let cardSecurityCodeErrorEmptyFourDigits = CheckoutLocalizationKey(localizationKey: .cardSecurityCodeErrorEmptyFourDigits)
    /// The error shown when a 3-digit security code is incomplete.
    /// English default: "Enter a valid security code. 3 digits on back of card".
    public static let cardSecurityCodeErrorIncompleteThreeDigits = CheckoutLocalizationKey(
        localizationKey: .cardSecurityCodeErrorIncompleteThreeDigits
    )
    /// The error shown when a 4-digit security code is incomplete.
    /// English default: "Enter a valid security code. 4 digits on front of card".
    public static let cardSecurityCodeErrorIncompleteFourDigits = CheckoutLocalizationKey(
        localizationKey: .cardSecurityCodeErrorIncompleteFourDigits
    )
    /// The title of the cardholder name field.
    /// English default: "Name on card".
    public static let cardHolderName = CheckoutLocalizationKey(localizationKey: .cardNameItemTitle)
    /// The error shown when the cardholder name is invalid.
    /// English default: "Enter name as shown on card".
    public static let cardHolderNameInvalid = CheckoutLocalizationKey(localizationKey: .cardNameItemInvalid)
    /// The label of the toggle that stores the card details for future payments.
    /// English default: "Remember my card details for future payments".
    public static let cardStoreDetailsLabel = CheckoutLocalizationKey(localizationKey: .cardStoreDetailsLabel)
    /// The description of the brand selector for dual-branded cards.
    /// English default: "You can select the card brand you prefer to pay with. This is optional.".
    public static let cardDualBrandSelectorDescription = CheckoutLocalizationKey(localizationKey: .cardDualBrandSelectorDescription)
    /// The card installments section title.
    public static let cardInstallmentsTitle = CheckoutLocalizationKey(localizationKey: .cardInstallmentsTitle)
    /// The one-time payment option title.
    public static let cardInstallmentsOneTimeLabel = CheckoutLocalizationKey(localizationKey: .cardInstallmentsOneTimeLabel)
    /// The revolving payment option title.
    public static let cardInstallmentsRevolvingLabel = CheckoutLocalizationKey(localizationKey: .cardInstallmentsRevolvingLabel)
    /// The regular installments option title. `%@` is replaced by the number of installments.
    public static let cardInstallmentsRegularLabel = CheckoutLocalizationKey(localizationKey: .cardInstallmentsRegularLabel)
    /// The card installments picker title.
    public static let cardInstallmentsPickerTitle = CheckoutLocalizationKey(localizationKey: .cardInstallmentsPickerTitle)
    /// The card installments picker description.
    public static let cardInstallmentsPickerDescription = CheckoutLocalizationKey(localizationKey: .cardInstallmentsPickerDescription)
    /// The one-time payment option description.
    public static let cardInstallmentsOneTimeDescription = CheckoutLocalizationKey(localizationKey: .cardInstallmentsOneTimeDescription)
    /// The revolving payment option description.
    public static let cardInstallmentsRevolvingDescription = CheckoutLocalizationKey(localizationKey: .cardInstallmentsRevolvingDescription)
    /// The regular installments option description. `%@` is replaced by the number of monthly payments.
    public static let cardInstallmentsRegularDescription = CheckoutLocalizationKey(localizationKey: .cardInstallmentsRegularDescription)
    /// The regular installments option description including the installment amount.
    /// The first `%@` is replaced by the number of payments and the second by the formatted amount.
    public static let cardInstallmentsRegularDescriptionWithPrice = CheckoutLocalizationKey(
        localizationKey: .cardInstallmentsRegularDescriptionWithPrice
    )
}

// MARK: - Drop-in

extension CheckoutLocalizationKey {
    /// The title of the screen for managing stored payment methods.
    /// English default: "Manage".
    public static let dropinStoredPaymentMethodManagementTitle = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodManagementTitle
    )
    /// The description of the screen for managing stored payment methods.
    /// English default: "Manage your favorite payment methods".
    public static let dropinStoredPaymentMethodManagementDescription = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodManagementDescription
    )
    /// The title of the cards section when managing stored payment methods.
    /// English default: "Cards".
    public static let dropinStoredPaymentMethodManagementCardsSectionTitle = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodManagementCardsSectionTitle
    )
    /// The title of the section for other stored payment methods when managing them.
    /// English default: "Other".
    public static let dropinStoredPaymentMethodManagementOthersSectionTitle = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodManagementOthersSectionTitle
    )
    /// The label of the button that removes a stored payment method.
    /// English default: "Remove".
    public static let dropinStoredPaymentMethodManagementRemoveLabel = CheckoutLocalizationKey(
        localizationKey: .removeButton
    )
    /// The label of the button that confirms removing a stored payment method. `%@` is replaced by the payment method name.
    /// English default: "Remove %@".
    public static let dropinStoredPaymentMethodManagementRemoveConfirmationLabel = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodManagementRemoveConfirmationLabel
    )
    /// The title shown when there are no stored payment methods to manage.
    /// English default: "Nothing here!".
    public static let dropinStoredPaymentMethodManagementEmptyTitle = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodManagementEmptyTitle
    )
    /// The description shown when there are no stored payment methods to manage.
    /// English default: "You have no saved payment methods.".
    public static let dropinStoredPaymentMethodManagementEmptyDescription = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodManagementEmptyDescription
    )
    /// The title of the payment options when managing stored payment methods.
    /// English default: "Payment solutions".
    public static let dropinStoredPaymentMethodManagementPaymentOptionsLabel = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodManagementPaymentOptionsLabel
    )
    /// The error shown when a stored payment method can't be removed.
    /// English default: "We were unable to remove your payment method, try again later.".
    public static let dropinStoredPaymentMethodManagementRemovalError = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodManagementRemovalError
    )
    /// The label of the button that shows the other payment methods on the preselected payment method screen.
    /// English default: "Other payment solutions".
    public static let dropinPreselectedPaymentMethodOtherPaymentMethodsButtonLabel = CheckoutLocalizationKey(
        localizationKey: .dropinPreselectedPaymentMethodOtherPaymentMethodsButtonLabel
    )
    /// The description of the payment method list.
    /// English default: "Select your preferred payment solution and complete the payment".
    public static let dropinPaymentMethodListDescriptionCompletePayment = CheckoutLocalizationKey(
        localizationKey: .dropinPaymentMethodListDescriptionCompletePayment
    )
    /// The description of the payment method list when the amount is zero.
    /// English default: "Select your preferred payment solution and save your details for future transactions".
    public static let dropinPaymentMethodListDescriptionSaveDetails = CheckoutLocalizationKey(
        localizationKey: .dropinPaymentMethodListDescriptionSaveDetails
    )
    /// The title of the payment method list when the amount is zero.
    /// English default: "Save details".
    public static let dropinPaymentMethodListTitleSaveDetails = CheckoutLocalizationKey(
        localizationKey: .dropinPaymentMethodListTitleSaveDetails
    )
    /// The title of the payment method list when there is no amount.
    /// English default: "Payment solutions".
    public static let dropinPaymentMethodListTitlePaymentOptions = CheckoutLocalizationKey(
        localizationKey: .dropinPaymentMethodListTitlePaymentOptions
    )
    /// The label of the pay button on the preselected payment method screen. `%@` is replaced by the payment method name.
    /// English default: "Use %@".
    public static let dropinPreselectedPaymentMethodButtonLabel = CheckoutLocalizationKey(
        localizationKey: .dropinPreselectedPaymentMethodButtonLabel
    )
    /// The title of the stored payment methods section in the payment method list.
    /// English default: "Favorites".
    public static let dropinPaymentMethodListFavoritesSectionTitle = CheckoutLocalizationKey(
        localizationKey: .paymentMethodsStoredMethods
    )
    /// The label of the button that opens the screen for managing stored payment methods.
    /// English default: "Manage".
    public static let dropinPaymentMethodListFavoritesSectionActionLabel = CheckoutLocalizationKey(
        localizationKey: .dropinPaymentMethodListFavoritesSectionActionLabel
    )
    /// The title of the section for the other payment methods when the list also shows stored payment methods.
    /// English default: "Others".
    public static let dropinPaymentMethodListPaymentOptionsSectionTitleWithFavorites = CheckoutLocalizationKey(
        localizationKey: .paymentMethodsOtherMethods
    )
    /// The description of a stored payment method when there is no amount. `%@` is replaced by the payment method name.
    /// English default: "Use %@ to pay".
    public static let dropinStoredPaymentMethodDescription = CheckoutLocalizationKey(localizationKey: .dropinStoredPaymentMethodDescription)
    /// The description of a stored payment method. The first `%@` is replaced by the payment method name
    /// and the second by the formatted amount.
    /// English default: "Use %1$@ to pay %2$@".
    public static let dropinStoredPaymentMethodDescriptionWithAmount = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodDescriptionWithAmount
    )
    /// The description of a stored payment method when the amount is zero. `%@` is replaced by the payment method name.
    /// English default: "Use %@ to save details".
    public static let dropinStoredPaymentMethodDescriptionSaveDetails = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodDescriptionSaveDetails
    )
    /// The status shown for an expired stored payment method.
    /// English default: "Expired".
    public static let dropinStoredPaymentMethodStatusExpired = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodStatusExpired
    )
    /// The description of the screen for payment methods without input fields.
    /// English default: "You will be guided to the next step of the process.".
    public static let dropinGenericPaymentMethodDescription = CheckoutLocalizationKey(
        localizationKey: .dropinGenericPaymentMethodDescription
    )
    /// The status shown while a payment method without input fields is processing.
    /// English default: "Processing…".
    public static let dropinGenericPaymentMethodProgressStatus = CheckoutLocalizationKey(
        localizationKey: .dropinGenericPaymentMethodProgressStatus
    )
}

// MARK: - Await

extension CheckoutLocalizationKey {
    /// The title of the screen shown while waiting for the shopper to complete the payment elsewhere.
    /// English default: "Awaiting".
    public static let awaitTitle = CheckoutLocalizationKey(localizationKey: .awaitTitle)
    /// The description of the screen shown while waiting for the shopper to complete the payment elsewhere.
    /// English default: "Complete the payment in the provider's application or website.".
    public static let awaitDescription = CheckoutLocalizationKey(localizationKey: .awaitDescription)
    /// The status shown while waiting for the shopper to complete the payment elsewhere.
    /// English default: "Awaiting completion…".
    public static let awaitStatus = CheckoutLocalizationKey(localizationKey: .awaitStatus)
}

// MARK: - Issuer list

extension CheckoutLocalizationKey {
    /// The description of the issuer list.
    /// English default: "Select your preferred option and press continue".
    public static let issuerListDescription = CheckoutLocalizationKey(localizationKey: .issuerListDescription)
    /// The error shown when no issuer is selected.
    /// English default: "Select an option to continue".
    public static let issuerListErrorNoSelection = CheckoutLocalizationKey(localizationKey: .issuerListErrorNoSelection)
}

// MARK: - BLIK

extension CheckoutLocalizationKey {
    /// The title of the BLIK code field.
    /// English default: "6-digit code".
    public static let blikCode = CheckoutLocalizationKey(localizationKey: .blikCode)
    /// The error shown when the BLIK code is invalid.
    /// English default: "Enter 6 numbers".
    public static let blikCodeInvalid = CheckoutLocalizationKey(localizationKey: .blikInvalid)
    /// The hint of the BLIK code field.
    /// English default: "Get the code from your banking app.".
    public static let blikHelperText = CheckoutLocalizationKey(localizationKey: .blikHelp)
}

// swiftlint:enable identifier_name

/// An interface for providing selective programmatic overrides of Adyen Checkout UI strings.
///
/// Use this provider when you need to override a small number of strings.
/// Return a non-`nil` value only for the keys you want to override;
/// returning `nil` will let the SDK apply its normal localization fallback chain.
///
/// ## Adding support for a completely new language
/// This protocol is not the recommended path for adding a language that the SDK does not ship.
/// Instead, place a `.strings` or `.xcstrings` file in your app bundle with the SDK's `adyen.*` and `adyen_checkout_*` keys
/// translated into the target language. The SDK resolves strings from `Bundle.main` first,
/// so your translations are picked up automatically with no provider required.
///
/// For all SDK keys and their English texts, see the SDK's
/// [English strings file](https://github.com/Adyen/adyen-ios/blob/develop/Adyen/Assets/en-US.lproj/Localizable.strings).
public protocol CheckoutLocalizationProvider {
    /// Returns a custom string for the given key.
    ///
    /// - Parameters:
    ///   - key: The key of the string the SDK is about to show.
    ///   - locale: The locale the SDK uses for the string.
    /// - Returns: The string to show, or `nil` to use the SDK's localization for the key.
    func localizedString(_ key: CheckoutLocalizationKey, locale: Locale) -> String?
}
