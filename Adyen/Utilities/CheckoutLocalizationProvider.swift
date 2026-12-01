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
/// Compare against the well-known static members (e.g. `.cardNumber`) to identify which
/// string the SDK is requesting. New keys may be added in future SDK versions — always
/// include a `default` branch when switching over values.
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
    public static let generalBack = CheckoutLocalizationKey(name: "generalBack")
    public static let generalCancel = CheckoutLocalizationKey(localizationKey: .cancelButton)
    public static let generalClose = CheckoutLocalizationKey(name: "generalClose")
    public static let generalOptional = CheckoutLocalizationKey(localizationKey: .fieldTitleOptional)
    public static let generalSearchHint = CheckoutLocalizationKey(localizationKey: .searchPlaceholder)
    public static let payButtonLabelZeroAmount = CheckoutLocalizationKey(localizationKey: .payButtonLabelZeroAmount)
    public static let storeDetailsLabel = CheckoutLocalizationKey(localizationKey: .storeDetailsLabel)
}

// MARK: - Address

extension CheckoutLocalizationKey {
    public static let addressCountryPickerTitle = CheckoutLocalizationKey(localizationKey: .addressCountryPickerTitle)
    public static let addressCountryPickerDescription = CheckoutLocalizationKey(localizationKey: .addressCountryPickerDescription)
}

// MARK: - Card

extension CheckoutLocalizationKey {
    public static let cardNumber = CheckoutLocalizationKey(localizationKey: .cardNumberItemTitle)
    public static let cardNumberInvalid = CheckoutLocalizationKey(localizationKey: .cardNumberItemInvalid)
    public static let cardExpiryDate = CheckoutLocalizationKey(localizationKey: .cardExpiryItemTitle)
    public static let cardExpiryDateHint = CheckoutLocalizationKey(localizationKey: .cardExpiryDateHint)
    public static let cardExpiryDateInvalid = CheckoutLocalizationKey(localizationKey: .cardExpiryItemInvalid)
    public static let cardExpiryDateInvalidTooOld = CheckoutLocalizationKey(name: "cardExpiryDateInvalidTooOld")
    public static let cardExpiryDateInvalidTooFarInTheFuture = CheckoutLocalizationKey(name: "cardExpiryDateInvalidTooFarInTheFuture")
    public static let cardSecurityCodeLabel = CheckoutLocalizationKey(localizationKey: .cardSecurityCodeLabel)
    public static let cardSecurityCodeHintThreeDigits = CheckoutLocalizationKey(localizationKey: .cardSecurityCodeHintThreeDigits)
    public static let cardSecurityCodeHintFourDigits = CheckoutLocalizationKey(localizationKey: .cardSecurityCodeHintFourDigits)
    public static let cardSecurityCodeErrorEmptyThreeDigits = CheckoutLocalizationKey(localizationKey: .cardSecurityCodeErrorEmptyThreeDigits)
    public static let cardSecurityCodeErrorEmptyFourDigits = CheckoutLocalizationKey(localizationKey: .cardSecurityCodeErrorEmptyFourDigits)
    public static let cardSecurityCodeErrorIncompleteThreeDigits = CheckoutLocalizationKey(
        localizationKey: .cardSecurityCodeErrorIncompleteThreeDigits
    )
    public static let cardSecurityCodeErrorIncompleteFourDigits = CheckoutLocalizationKey(
        localizationKey: .cardSecurityCodeErrorIncompleteFourDigits
    )
    public static let cardHolderName = CheckoutLocalizationKey(localizationKey: .cardNameItemTitle)
    public static let cardHolderNameInvalid = CheckoutLocalizationKey(localizationKey: .cardNameItemInvalid)
    public static let cardStoreDetailsLabel = CheckoutLocalizationKey(localizationKey: .cardStoreDetailsLabel)
    public static let cardDualBrandSelectorDescription = CheckoutLocalizationKey(localizationKey: .cardDualBrandSelectorDescription)
    public static let cardSocialSecurityNumber = CheckoutLocalizationKey(name: "cardSocialSecurityNumber")
    public static let cardSocialSecurityNumberInvalid = CheckoutLocalizationKey(name: "cardSocialSecurityNumberInvalid")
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
    public static let dropinStoredPaymentMethodManagementTitle = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodManagementTitle
    )
    public static let dropinStoredPaymentMethodManagementDescription = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodManagementDescription
    )
    public static let dropinStoredPaymentMethodManagementCardsSectionTitle = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodManagementCardsSectionTitle
    )
    public static let dropinStoredPaymentMethodManagementOthersSectionTitle = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodManagementOthersSectionTitle
    )
    public static let dropInManageFavoritesRemove = CheckoutLocalizationKey(name: "dropInManageFavoritesRemove")
    public static let dropinStoredPaymentMethodManagementRemoveConfirmationLabel = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodManagementRemoveConfirmationLabel
    )
    public static let dropinStoredPaymentMethodManagementEmptyTitle = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodManagementEmptyTitle
    )
    public static let dropinStoredPaymentMethodManagementEmptyDescription = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodManagementEmptyDescription
    )
    public static let dropinStoredPaymentMethodManagementPaymentOptionsLabel = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodManagementPaymentOptionsLabel
    )
    public static let dropinStoredPaymentMethodManagementRemovalError = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodManagementRemovalError
    )
    public static let dropinPreselectedPaymentMethodButtonLabelOtherPaymentMethods = CheckoutLocalizationKey(
        localizationKey: .dropinPreselectedPaymentMethodButtonLabelOtherPaymentMethods
    )
    public static let dropinPaymentMethodListDescriptionCompletePayment = CheckoutLocalizationKey(
        localizationKey: .dropinPaymentMethodListDescriptionCompletePayment
    )
    public static let dropinPaymentMethodListDescriptionSaveDetails = CheckoutLocalizationKey(
        localizationKey: .dropinPaymentMethodListDescriptionSaveDetails
    )
    public static let dropinPaymentMethodListTitleSaveDetails = CheckoutLocalizationKey(
        localizationKey: .dropinPaymentMethodListTitleSaveDetails
    )
    public static let dropinPaymentMethodListTitlePaymentOptions = CheckoutLocalizationKey(
        localizationKey: .dropinPaymentMethodListTitlePaymentOptions
    )
    public static let dropinPreselectedPaymentMethodButtonLabel = CheckoutLocalizationKey(
        localizationKey: .dropinPreselectedPaymentMethodButtonLabel
    )
    // swiftlint:disable:next line_length
    public static let dropInPaymentMethodListFavoritesSectionTitle = CheckoutLocalizationKey(name: "dropInPaymentMethodListFavoritesSectionTitle")
    public static let dropinPaymentMethodListFavoritesSectionActionLabel = CheckoutLocalizationKey(
        localizationKey: .dropinPaymentMethodListFavoritesSectionActionLabel
    )
    // swiftlint:disable:next line_length
    public static let dropInPaymentMethodListOptionsSectionTitle = CheckoutLocalizationKey(name: "dropInPaymentMethodListOptionsSectionTitle")
    // swiftlint:disable:next line_length
    public static let dropInPaymentMethodListOptionsTitleWithFavorites = CheckoutLocalizationKey(name: "dropInPaymentMethodListOptionsTitleWithFavorites")
    public static let dropInPaymentMethodCardDescription = CheckoutLocalizationKey(name: "dropInPaymentMethodCardDescription")
    public static let dropinStoredPaymentMethodDescription = CheckoutLocalizationKey(localizationKey: .dropinStoredPaymentMethodDescription)
    // swiftlint:disable:next line_length
    public static let dropinStoredPaymentMethodDescriptionWithAmount = CheckoutLocalizationKey(localizationKey: .dropinStoredPaymentMethodDescriptionWithAmount)
    // swiftlint:disable:next line_length
    public static let dropinStoredPaymentMethodDescriptionSaveDetails = CheckoutLocalizationKey(localizationKey: .dropinStoredPaymentMethodDescriptionSaveDetails)
    public static let dropinStoredPaymentMethodStatusExpired = CheckoutLocalizationKey(
        localizationKey: .dropinStoredPaymentMethodStatusExpired
    )
    public static let dropinGenericPaymentMethodDescription = CheckoutLocalizationKey(
        localizationKey: .dropinGenericPaymentMethodDescription
    )
    public static let dropinGenericPaymentMethodProgressStatus = CheckoutLocalizationKey(
        localizationKey: .dropinGenericPaymentMethodProgressStatus
    )
}

// MARK: - Await

extension CheckoutLocalizationKey {
    public static let awaitTitle = CheckoutLocalizationKey(localizationKey: .awaitTitle)
    public static let awaitDescription = CheckoutLocalizationKey(localizationKey: .awaitDescription)
    public static let awaitStatus = CheckoutLocalizationKey(localizationKey: .awaitStatus)
}

// MARK: - MBWay

extension CheckoutLocalizationKey {
    public static let mbwayCountryCode = CheckoutLocalizationKey(name: "mbwayCountryCode")
    public static let mbwayInvalidPhoneNumber = CheckoutLocalizationKey(name: "mbwayInvalidPhoneNumber")
    public static let mbwayPhoneNumber = CheckoutLocalizationKey(name: "mbwayPhoneNumber")
}

// MARK: - BLIK

extension CheckoutLocalizationKey {
    public static let blikCode = CheckoutLocalizationKey(localizationKey: .blikCode)
    public static let blikCodeHint = CheckoutLocalizationKey(name: "blikCodeHint")
    public static let blikCodeInvalid = CheckoutLocalizationKey(localizationKey: .blikInvalid)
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
// TODO: Provide reference doc/link to the file with all SDK keys
public protocol CheckoutLocalizationProvider {
    func localizedString(_ key: CheckoutLocalizationKey, locale: Locale) -> String?
}
