//
// Copyright (c) 2021 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import AdyenUI

/// Card component configuration.
public struct CardConfiguration: PaymentComponentConfiguration, AnyPersonalInformationConfiguration {
    
    package let componentType: Adyen.CheckoutComponentType = .payment(.scheme)
    
    package var theme: CheckoutTheme
    
    /// Describes the component's UI style.
    package var style: FormComponentStyle

    /// A boolean value that determines whether the payment button is displayed. Defaults to `true`.
    package var showsSubmitButton: Bool

    /// The shopper's information to be prefilled.
    package var shopperInformation: PrefilledShopperInformation?
    
    package var localizationParameters: LocalizationParameters?

    package var localizationProvider: (any CheckoutLocalizationProvider)?

    /// Indicates if the field for entering the cardholder name should be displayed in the form. Defaults to false.
    internal var showCardholderName: Bool

    /// Indicates if the field for storing the card payment method should be displayed in the form. Defaults to true.
    internal var showStorePaymentMethod: Bool

    /// Indicates whether to show the security code field at all. Defaults to true.
    internal var showSecurityCode: Bool

    /// Indicates whether to show the security fields for South Korea issued cards. Defaults to `auto`.
    /// In AUTO mode the field will appear only for card issued in "KR" (South Korea).
    internal var koreanAuthenticationVisibility: FieldVisibility

    /// Indicates the visibility mode for the social security number field (CPF/CNPJ) for Brazilian cards. Defaults to `auto`.
    /// In `auto` mode the field will appear based on card bin lookup.
    internal var socialSecurityNumberVisibility: FieldVisibility

    /// Indicates whether to show the security code field for stored cards. Defaults to true.
    internal var showSecurityCodeForStoredCard: Bool

    /// The list of supported card brands.  Defaults to nil.
    /// By default list of supported brands is extracted from component's `AnyCardPaymentMethodModel`.
    /// Use this property to enforce a custom collection of card brands.
    internal var supportedCardBrands: [CardBrand]?

    /// Installments options to present to the user.
    internal var installmentConfiguration: InstallmentConfiguration?
    
    /// Billing address fields configurations.
    internal var billingAddressMode: BillingAddressMode
    
    /// The type used for the bin lookup
    internal var binLookupType: BinLookupRequestType
    
    /// Indicates whether or not to show the supported card brand logos under the card number item
    internal var showSupportedCardBrandLogos: Bool

    /// Indicates whether the card scanner button is shown in the card number field. Defaults to true.
    internal var showCardScanner: Bool
    
    // TODO: Add onFieldValidationChange closure that provides field validation
    // updates including last 4 digits, or add it here after deciding on alignment.

    /// Initializes a new instance of `CardConfiguration`.
    public init() {
        self.theme = .init()
        self.style = FormComponentStyle()
        self.showSecurityCodeForStoredCard = true
        self.billingAddressMode = .none
        self.showsSubmitButton = true
        self.showCardholderName = false
        self.showSecurityCode = true
        self.showStorePaymentMethod = true
        self.koreanAuthenticationVisibility = .auto
        self.socialSecurityNumberVisibility = .auto
        self.binLookupType = .card
        self.showSupportedCardBrandLogos = true
        self.showCardScanner = true
    }

    /// Throws when address lookup is enabled and the callbacks contain no `AddressCallbacks`.
    package func validate(_ callbacks: AdditionalCallbacksStore) throws {
        guard case .lookup = billingAddressMode, callbacks.callbacks(of: AddressCallbacks.self) == nil else { return }
        throw CheckoutError(
            code: .invalidConfiguration,
            message: "Address lookup requires AddressCallbacks in the checkout callbacks."
        )
    }

    internal func showAdditionalAuthenticationFields(for issuingCountryCode: String?) -> Bool {
        koreanAuthenticationVisibility != .hide && issuingCountryCode == "KR"
    }
}

// MARK: - Public modifiers

extension CardConfiguration {

    /// Sets the shopper's information to be prefilled.
    /// - Parameter shopperInformation: The shopper's information to be prefilled.
    /// - Returns: A modified copy of the configuration.
    public func shopperInformation(_ shopperInformation: PrefilledShopperInformation) -> Self {
        var copy = self
        copy.shopperInformation = shopperInformation
        return copy
    }
    
    /// Sets whether the field for storing the card payment method should be displayed in the form.
    /// - Parameter showStorePaymentMethod: Boolean value indicating if the store payment method toggle should be shown.
    /// - Returns: A modified copy of the configuration.
    public func showStorePaymentMethod(_ showStorePaymentMethod: Bool) -> Self {
        var copy = self
        copy.showStorePaymentMethod = showStorePaymentMethod
        return copy
    }
    
    /// Sets whether to show the security code field.
    /// - Parameter showSecurityCode: Boolean value indicating if the security code field should be shown.
    /// - Returns: A modified copy of the configuration.
    public func showSecurityCode(_ showSecurityCode: Bool) -> Self {
        var copy = self
        copy.showSecurityCode = showSecurityCode
        return copy
    }
    
    /// Sets whether to show the cardholder name field.
    /// - Parameter showCardholderName: Boolean value indicating if the cardholder name field should be shown.
    /// - Returns: A modified copy of the configuration.
    public func showCardholderName(_ showCardholderName: Bool) -> Self {
        var copy = self
        copy.showCardholderName = showCardholderName
        return copy
    }
    
    /// Sets whether the card scanner button is shown in the card number field.
    /// When disabled, the card scanner is not initialized.
    /// - Parameter showCardScanner: Boolean value indicating if the card scanner button should be shown.
    /// - Returns: A modified copy of the configuration.
    public func showCardScanner(_ showCardScanner: Bool) -> Self {
        var copy = self
        copy.showCardScanner = showCardScanner
        return copy
    }
    
    /// Sets the visibility mode for the security fields for South Korea issued cards.
    /// - Parameter koreanAuthenticationVisibility: The visibility mode. In `.auto` mode the field will appear
    /// only for cards issued in "KR" (South Korea).
    /// - Returns: A modified copy of the configuration.
    public func koreanAuthenticationVisibility(_ koreanAuthenticationVisibility: FieldVisibility) -> Self {
        var copy = self
        copy.koreanAuthenticationVisibility = koreanAuthenticationVisibility
        return copy
    }
    
    /// Sets the visibility mode for the social security number field (CPF/CNPJ) for Brazilian cards.
    /// - Parameter socialSecurityNumberVisibility: The visibility mode. In `.auto` mode the field will appear based on card bin lookup.
    /// - Returns: A modified copy of the configuration.
    public func socialSecurityNumberVisibility(_ socialSecurityNumberVisibility: FieldVisibility) -> Self {
        var copy = self
        copy.socialSecurityNumberVisibility = socialSecurityNumberVisibility
        return copy
    }
    
    /// Sets whether to show the security code field for stored cards.
    /// - Parameter showSecurityCodeForStoredCard: Boolean value indicating if the security code field should be shown for stored cards.
    /// - Returns: A modified copy of the configuration.
    public func showSecurityCodeForStoredCard(_ showSecurityCodeForStoredCard: Bool) -> Self {
        var copy = self
        copy.showSecurityCodeForStoredCard = showSecurityCodeForStoredCard
        return copy
    }
    
    /// Sets the list of supported card brands.
    /// By default the list of supported brands is extracted from component's `AnyCardPaymentMethodModel`.
    /// Use this to enforce a custom collection of card brands.
    /// - Parameter supportedCardBrands: The list of supported card brands, or `nil` to use the default.
    /// - Returns: A modified copy of the configuration.
    public func supportedCardBrands(_ supportedCardBrands: [CardBrand]?) -> Self {
        var copy = self
        copy.supportedCardBrands = supportedCardBrands
        return copy
    }
    
    /// Sets the installment configuration.
    ///
    /// Installments are not shown for debit card payment methods.
    /// - Parameter installmentConfiguration: The installment options to present to the user, or `nil` for no installments.
    /// - Returns: A modified copy of the configuration.
    public func installmentConfiguration(_ installmentConfiguration: InstallmentConfiguration?) -> Self {
        var copy = self
        copy.installmentConfiguration = installmentConfiguration
        return copy
    }
    
    /// Sets the billing address mode.
    /// - Parameter mode: The billing address display mode.
    /// - Returns: A modified copy of the configuration.
    public func billingAddressMode(_ mode: BillingAddressMode) -> Self {
        var copy = self
        copy.billingAddressMode = mode
        return copy
    }
    
}

extension CardConfiguration {

    /// The mode of input field on Component UI
    public enum FieldVisibility: String, Codable, CaseIterable {

        /// Always show the field.
        case show

        /// Never show the field.
        case hide

        /// Show the field when a specific condition is met.
        case auto
    }

}

extension CardConfiguration {

    /// Returns a copy with the session's store payment method visibility and installments applied.
    package func applying(_ session: SessionComponentConfiguration) -> Self {
        showStorePaymentMethod(session.showStorePaymentMethod)
            .installmentConfiguration(session.installmentConfiguration)
    }

    /// Returns a copy without installments when the payment method is a debit card.
    internal func applying(_ paymentMethod: AnyCardPaymentMethodModel) -> Self {
        paymentMethod.fundingSource == .debit ? installmentConfiguration(nil) : self
    }
}
