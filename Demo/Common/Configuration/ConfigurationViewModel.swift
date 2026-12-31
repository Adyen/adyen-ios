//
// Copyright (c) 2021 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import AdyenCard
import SwiftUI
import UIKit

internal final class ConfigurationViewModel: ObservableObject {
    
    @Published internal var countryCode: String = ""
    @Published internal var currencyCode: String = ""
    @Published internal var value: String = ""
    @Published internal var merchantAccount: String = ""
    @Published internal var showCardholderName = false
    @Published internal var showStorePaymentMethod = true
    @Published internal var showSecurityCodeForStoredCard = true
    @Published internal var showSecurityCode = true
    @Published internal var showCardScanner = true
    @Published internal var billingAddress: BillingAddressModeDemoSetting = .none
    @Published internal var socialSecurityNumberVisibility: CheckoutFieldVisibility = .auto
    @Published internal var koreanAuthenticationVisibility: CheckoutFieldVisibility = .auto
    @Published internal var showRemovePaymentMethodButton: Bool = true
    @Published internal var hideStoredPaymentMethods: Bool = false
    @Published internal var startWithLastStoredPaymentMethod: Bool = true
    
    /// Controls the setting to configure the option to force redirect action to authenticate using a Card instead of native.
    @Published internal var allowForceCardRedirectAction: Bool = false
    
    @Published internal var applePayMerchantIdentifier: String = ""
    @Published internal var applePayDidAuthorizeSuccessful: Bool = true
    @Published internal var allowOnboarding: Bool = false
    @Published internal var applePayOnBeforeSubmitMode: ApplePaySettings.OnBeforeSubmitMode = .updateData
    @Published internal var applePaySupports3DS: Bool = true
    @Published internal var applePaySupportsEMV: Bool = false
    @Published internal var applePayExpress: Bool = false
    @Published internal var analyticsIsEnabled: Bool = true
    @Published internal var installmentOptionsMode: CardInstallmentOptionsMode = .none
    @Published internal var showInstallmentAmount: Bool = false
    @Published internal var splitCardFundingSources: Bool = false

    @Published internal var selectedTheme: ExampleAppTheme = .defaultTheme
    /// The Custom theme colors being edited. Nil when Custom has no colors yet.
    @Published internal var customThemeColors: CustomThemeColors?

    @Published internal var isServerAuthenticationEnabled: Bool = false
    @Published internal var serverPassword: String = ""

    private let onDone: (DemoAppSettings) -> Void
    private let configuration: DemoAppSettings
    
    internal init(
        configuration: DemoAppSettings,
        onDone: @escaping (DemoAppSettings) -> Void
    ) {
        self.onDone = onDone
        self.configuration = configuration
        
        applyConfiguration(configuration)
    }
    
    private func applyConfiguration(_ configuration: DemoAppSettings) {
        self.countryCode = configuration.countryCode
        self.currencyCode = configuration.currencyCode
        self.value = configuration.value.description
        self.merchantAccount = configuration.merchantAccount
        self.showCardholderName = configuration.cardSettings.showCardholderName
        self.showStorePaymentMethod = configuration.cardSettings.showStorePaymentMethod
        self.showSecurityCodeForStoredCard = configuration.cardSettings.showSecurityCodeForStoredCard
        self.showSecurityCode = configuration.cardSettings.showSecurityCode
        self.showCardScanner = configuration.cardSettings.showCardScanner
        self.billingAddress = configuration.cardSettings.billingAddress
        self.socialSecurityNumberVisibility = configuration.cardSettings.socialSecurityNumberVisibility
        self.koreanAuthenticationVisibility = configuration.cardSettings.koreanAuthenticationVisibility
        self.showRemovePaymentMethodButton = configuration.dropInSettings.showRemovePaymentMethodButton
        self.hideStoredPaymentMethods = configuration.dropInSettings.hideStoredPaymentMethods
        self.startWithLastStoredPaymentMethod = configuration.dropInSettings.startWithLastStoredPaymentMethod
        self.allowForceCardRedirectAction = configuration.threeDSConfigurationSettings.allowForceCardRedirectAction
        self.applePayMerchantIdentifier = configuration.applePaySettings.merchantIdentifier
        self.allowOnboarding = configuration.applePaySettings.allowOnboarding
        self.applePayDidAuthorizeSuccessful = configuration.applePaySettings.didAuthorizeSuccessful
        self.applePayOnBeforeSubmitMode = configuration.applePaySettings.onBeforeSubmitMode
        self.applePaySupports3DS = configuration.applePaySettings.supports3DS
        self.applePaySupportsEMV = configuration.applePaySettings.supportsEMV
        self.applePayExpress = configuration.applePaySettings.applePayExpress
        self.analyticsIsEnabled = configuration.analyticsSettings.isEnabled
        self.installmentOptionsMode = configuration.cardSettings.resolvedInstallmentOptionsMode
        self.showInstallmentAmount = configuration.cardSettings.showsInstallmentAmount
        self.splitCardFundingSources = configuration.cardSettings.splitCardFundingSources

        self.selectedTheme = configuration.themeSettings.theme
        self.customThemeColors = configuration.themeSettings.customColors
        self.isServerAuthenticationEnabled = configuration.netlifySettings?.isEnabled ?? false
        self.serverPassword = configuration.netlifySettings?.password ?? ""
    }
    
    /// Selects a theme. When Custom is selected, it starts from the saved theme's colors
    /// unless the custom colors were already copied or edited during this visit.
    /// If the saved theme is Custom, the saved custom colors are kept.
    internal func selectTheme(_ theme: ExampleAppTheme, traitCollection: UITraitCollection) {
        let saved = configuration.themeSettings
        if theme == .custom, saved.theme != .custom, customThemeColors == saved.customColors {
            customThemeColors = CustomThemeColors(preset: saved.theme, traitCollection: traitCollection)
        }
        selectedTheme = theme
    }
    
    internal func doneTapped() {
        onDone(currentConfiguration)
    }
    
    internal func defaultTapped() {
        let serverPassword = serverPassword
        applyConfiguration(DemoAppSettings.defaultConfiguration)
        self.serverPassword = serverPassword
    }
    
    private var currentConfiguration: DemoAppSettings {
        DemoAppSettings(
            countryCode: countryCode,
            value: Int(value) ?? configuration.value,
            currencyCode: currencyCode,
            merchantAccount: merchantAccount,
            cardSettings: CardSettings(
                showCardholderName: showCardholderName,
                showStorePaymentMethod: showStorePaymentMethod,
                showSecurityCodeForStoredCard: showSecurityCodeForStoredCard,
                showSecurityCode: showSecurityCode,
                showCardScanner: showCardScanner,
                billingAddress: billingAddress,
                socialSecurityNumberVisibility: socialSecurityNumberVisibility,
                koreanAuthenticationVisibility: koreanAuthenticationVisibility,
                enableInstallments: installmentOptionsMode.isEnabled,
                installmentOptionsMode: installmentOptionsMode,
                showsInstallmentAmount: showInstallmentAmount,
                splitCardFundingSources: splitCardFundingSources
            ),
            dropInSettings: DropInSettings(
                showRemovePaymentMethodButton: showRemovePaymentMethodButton,
                hideStoredPaymentMethods: hideStoredPaymentMethods,
                startWithLastStoredPaymentMethod: startWithLastStoredPaymentMethod
            ),
            threeDSConfigurationSettings: ThreeDSConfigurationSettings(
                allowForceCardRedirectAction: allowForceCardRedirectAction
            ),
            applePaySettings: ApplePaySettings(
                merchantIdentifier: applePayMerchantIdentifier,
                allowOnboarding: allowOnboarding,
                didAuthorizeSuccessful: applePayDidAuthorizeSuccessful,
                onBeforeSubmitMode: applePayOnBeforeSubmitMode,
                supports3DS: applePaySupports3DS,
                supportsEMV: applePaySupportsEMV,
                applePayExpress: applePayExpress
            ),
            analyticsSettings: AnalyticsSettings(isEnabled: analyticsIsEnabled),
            themeSettings: ThemeSettings(
                selectedTheme: selectedTheme.rawValue,
                customColors: customThemeColors
            ),
            netlifySettings: NetlifySettings(
                isEnabled: isServerAuthenticationEnabled,
                password: serverPassword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : serverPassword
            )
        )
    }

    internal static let currencies: [CurrencyDisplayInfo] = {
        let currencyCodeKey = NSLocale.Key.currencyCode.rawValue
        let uniqueCurrencies = Set(
            NSLocale.isoCurrencyCodes
                .compactMap { code -> CurrencyDisplayInfo? in
                    let locale = NSLocale(localeIdentifier: NSLocale.localeIdentifier(fromComponents: [currencyCodeKey: code]))
                    return locale.currencyCode
                        .map { CurrencyDisplayInfo(code: $0, symbol: locale.currencySymbol) }
                }
        )
        
        return Array(uniqueCurrencies).sorted()
    }()
    
    internal static let countries: [CountryDisplayInfo] = {
        let countryCodeKey = NSLocale.Key.countryCode.rawValue
        return NSLocale.isoCountryCodes.compactMap { code -> CountryDisplayInfo? in
            let identifier = NSLocale.localeIdentifier(fromComponents: [countryCodeKey: code])
            return (NSLocale.current as NSLocale).displayName(forKey: .identifier, value: identifier)
                .map { CountryDisplayInfo(code: code, name: $0) }
        }
    }()
}

internal struct CountryDisplayInfo: Hashable {
    internal let code: String
    internal let name: String
}

internal struct CurrencyDisplayInfo: Hashable, Comparable {
    internal let code: String
    internal let symbol: String
    
    internal static func < (lhs: CurrencyDisplayInfo, rhs: CurrencyDisplayInfo) -> Bool {
        lhs.code < rhs.code
    }
}
