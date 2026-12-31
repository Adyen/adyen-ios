//
// Copyright (c) 2017 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import AdyenActions
import AdyenCard
import AdyenComponents
import AdyenDropIn
import AdyenUI
import Foundation
import PassKit

internal enum ConfigurationConstants {
    // swiftlint:disable explicit_acl
    // swiftlint:disable line_length
    
    /// Please use your own web server between your app and adyen checkout API.
    static let demoServerEnvironment = DemoCheckoutAPIEnvironment.test
    
    static let componentsEnvironment = Environment.test
    
    static let appName = "Adyen Demo"
    
    static let reference = "Test Order Reference - iOS UIHost"
    
    static var returnUrl: URL {
        .init(string: "ui-host://payments")!
    }
    
    static let shopperReference = "iOS Checkout Shopper"

    static let shopperEmail = "checkoutShopperiOS@example.org"
    static let recurringProcessingModel = "CardOnFile"

    static var apiContext: APIContext {
        if let apiContext = try? APIContext(environment: componentsEnvironment, clientKey: clientKey) {
            return apiContext
        }
        // swiftlint:disable:next force_try
        return try! APIContext(environment: componentsEnvironment, clientKey: "local_DUMMYKEYFORTESTING")
    }

    static let clientKey = secretValue(for: .clientKey)
    
    static let serverUrl = secretValue(for: .serverUrl)
    
    static let merchantAccount = secretValue(for: .merchantAccount)
    
    static let adyenServerKey = secretValue(for: .adyenServerKey)

    static let appleTeamIdentifier = secretValue(for: .appleTeamIdentifier)

    static let applePayMerchantIdentifier = secretValue(for: .applePayMerchantIdentifier)

    static let lineItems = [[
        "description": "Socks",
        "quantity": "2",
        "amountIncludingTax": "300",
        "amountExcludingTax": "248",
        "taxAmount": "52",
        "id": "Item #2"
    ]]
    
    /// sample mandate object (e.g., for PayTo)
    static let mandate = [
        "amount": "\(current.amount.value)",
        "amountRule": "max",
        "endsAt": "2027-10-01",
        "frequency": "adhoc",
        "remarks": "Remark on mandate"
    ]
    
    static var delegatedAuthenticationConfigurations: AuthenticationConfiguration.DelegatedAuthentication {
        .init(relyingPartyIdentifier: "test-authentication-adyen.netlify.app")
    }

    static var shippingMethods: [PKShippingMethod] = {
        var shippingByCar = PKShippingMethod(label: "By car", amount: NSDecimalNumber(5.0))
        shippingByCar.identifier = "car"
        shippingByCar.detail = "Tomorrow"

        var shippingByPlane = PKShippingMethod(label: "By Plane", amount: NSDecimalNumber(50.0))
        shippingByPlane.identifier = "plane"
        shippingByPlane.detail = "Today"
        
        return [shippingByCar, shippingByPlane]
    }()
    
    static var current = DemoAppSettings.loadConfiguration() {
        didSet { DemoAppSettings.saveConfiguration(current) }
    }

    // swiftlint:enable explicit_acl
    // swiftlint:enable line_length
}

internal enum CardInstallmentOptionsMode: String, Codable, CaseIterable, Hashable {
    case none
    case defaultOptions
    case defaultWithRevolving
    case cardBasedVisa

    internal var isEnabled: Bool {
        self != .none
    }

    internal var displayName: String {
        switch self {
        case .none: return "None"
        case .defaultOptions: return "Default installment options"
        case .defaultWithRevolving: return "Default options with revolving"
        case .cardBasedVisa: return "Card based options (VISA)"
        }
    }
}

internal struct CardSettings: Codable {
    internal var showCardholderName = false
    internal var showStorePaymentMethod = true
    internal var showSecurityCodeForStoredCard = true
    internal var showSecurityCode = true
    internal var showCardScanner = true
    internal var billingAddress: BillingAddressModeDemoSetting = .none
    internal var socialSecurityNumberVisibility: CheckoutFieldVisibility = .auto
    internal var koreanAuthenticationVisibility: CheckoutFieldVisibility = .auto
    // Kept to resolve settings persisted before installmentOptionsMode was introduced.
    internal var enableInstallments = false
    internal var installmentOptionsMode: CardInstallmentOptionsMode? = nil
    internal var showsInstallmentAmount = false
    internal var splitCardFundingSources = false

    internal var resolvedInstallmentOptionsMode: CardInstallmentOptionsMode {
        installmentOptionsMode ?? (enableInstallments ? .defaultOptions : .none)
    }
}

/// The demo app's billing address configuration, selected in the card settings.
///
/// It mirrors the SDK's `BillingAddressMode`
internal enum BillingAddressModeDemoSetting: Codable, Hashable, CaseIterable {
    case none
    case postalCode(hideForCardBrands: Set<String> = [])
    case full(supportedCountryCodes: Set<String> = [], hideForCardBrands: Set<String> = [])
    case lookup(hideForCardBrands: Set<String> = [])
    case lookupMapKit(hideForCardBrands: Set<String> = [])

    internal static var allCases: [BillingAddressModeDemoSetting] {
        [.none, .postalCode(), .full(), .lookup(), .lookupMapKit()]
    }

    internal var displayName: String {
        switch self {
        case .full: return "Full"
        case .lookup: return "Lookup (Dummy Data)"
        case .lookupMapKit: return "Lookup (MapKit)"
        case .postalCode: return "Postal code"
        case .none: return "None"
        }
    }
}

internal struct DropInSettings: Codable {
    internal var showRemovePaymentMethodButton: Bool = false
    internal var hideStoredPaymentMethods: Bool = false
    internal var startWithLastStoredPaymentMethod: Bool = true
}

internal struct ThreeDSConfigurationSettings: Codable {
    internal var allowForceCardRedirectAction: Bool
}

internal struct ApplePaySettings: Codable {
    internal var merchantIdentifier: String
    internal var allowOnboarding: Bool = false
    internal var didAuthorizeSuccessful: Bool = true
    internal var onBeforeSubmitMode: OnBeforeSubmitMode = .updateData
    internal var supports3DS: Bool = true
    internal var supportsEMV: Bool = false
    internal var applePayExpress: Bool = false

    /// The merchant capabilities used by the demo payment requests.
    internal var merchantCapabilities: PKMerchantCapability {
        var capabilities: PKMerchantCapability = [.credit, .debit]
        if supports3DS {
            capabilities.insert(.capability3DS)
        }
        if supportsEMV {
            capabilities.insert(.emv)
        }
        return capabilities
    }

    internal enum OnBeforeSubmitMode: String, Codable, CaseIterable {
        case updateData
        case abort
        case patchSession
    }
}

internal struct AnalyticsSettings: Codable {
    internal var isEnabled: Bool = true
}

internal struct ThemeSettings: Codable {
    internal var selectedTheme: String = ExampleAppTheme.defaultOption.rawValue
    /// The colors picked for the Custom theme, or `nil` until Custom is first selected.
    ///
    /// Optional so that settings saved before this property existed still decode.
    internal var customColors: CustomThemeColors?
    
    internal var theme: ExampleAppTheme {
        ExampleAppTheme(rawValue: selectedTheme) ?? .defaultTheme
    }
    
    /// The theme applied to every demo example.
    ///
    /// The single place that turns the selected theme, including Custom, into a `CheckoutTheme`.
    internal var checkoutTheme: CheckoutTheme {
        guard theme == .custom, let customColors else { return theme.theme }
        return CheckoutTheme(colors: customColors.checkoutColors)
    }
}

/// The settings to log in to a server protected with Netlify password protection.
internal struct NetlifySettings: Codable {
    internal var isEnabled: Bool = false
    internal var password: String?

    /// The password to log in with, or `nil` when authentication is off or no password is set.
    internal var activePassword: String? {
        isEnabled ? password : nil
    }
}

internal struct DemoAppSettings: Codable {
    private static let defaultsKey = "ConfigurationKey"
    
    internal var countryCode: String
    internal let value: Int
    internal var currencyCode: String
    internal let merchantAccount: String
    internal let cardSettings: CardSettings
    internal let dropInSettings: DropInSettings
    internal let threeDSConfigurationSettings: ThreeDSConfigurationSettings
    internal let applePaySettings: ApplePaySettings
    internal let analyticsSettings: AnalyticsSettings
    internal let themeSettings: ThemeSettings
    /// Optional so that settings saved before this property existed still decode.
    internal var netlifySettings: NetlifySettings?

    internal var amount: Amount {
        Amount(value: value, currencyCode: currencyCode, localeIdentifier: nil)
    }

    internal static let installmentMonthValues: [Int] = [2, 3]
    internal static let installmentPreselectedValue: Int = 2

    internal var installmentConfiguration: InstallmentConfiguration? {
        let mode = cardSettings.resolvedInstallmentOptionsMode
        guard mode.isEnabled else { return nil }

        let options = InstallmentOptions(
            values: Self.installmentMonthValues,
            plans: mode == .defaultWithRevolving ? [.regular, .revolving] : [.regular]
        )
        if mode == .cardBasedVisa {
            return InstallmentConfiguration(
                cardBasedOptions: [.visa: options],
                showInstallmentAmount: cardSettings.showsInstallmentAmount
            )
        }

        return InstallmentConfiguration(
            defaultOptions: options,
            showInstallmentAmount: cardSettings.showsInstallmentAmount
        )
    }
    
    internal static let defaultConfiguration = DemoAppSettings(
        countryCode: "NL",
        value: 17408,
        currencyCode: "EUR",
        merchantAccount: ConfigurationConstants.merchantAccount,
        cardSettings: defaultCardSettings,
        dropInSettings: defaultDropInSettings,
        threeDSConfigurationSettings: threeDSConfigurationSettings,
        applePaySettings: defaultApplePaySettings,
        analyticsSettings: defaultAnalyticsSettings,
        themeSettings: defaultThemeSettings
    )

    internal static let defaultCardSettings = CardSettings(
        showCardholderName: false,
        showStorePaymentMethod: true,
        showSecurityCodeForStoredCard: true,
        showSecurityCode: true,
        showCardScanner: true,
        billingAddress: .none,
        socialSecurityNumberVisibility: .auto,
        koreanAuthenticationVisibility: .auto,
        enableInstallments: false,
        showsInstallmentAmount: false,
        splitCardFundingSources: false
    )

    internal static let defaultDropInSettings = DropInSettings(
        showRemovePaymentMethodButton: false,
        hideStoredPaymentMethods: false,
        startWithLastStoredPaymentMethod: true
    )
    
    internal static let threeDSConfigurationSettings = ThreeDSConfigurationSettings(
        allowForceCardRedirectAction: false
    )

    internal static let defaultApplePaySettings = ApplePaySettings(
        merchantIdentifier: ConfigurationConstants.applePayMerchantIdentifier,
        allowOnboarding: false,
        didAuthorizeSuccessful: true,
        onBeforeSubmitMode: .updateData,
        supports3DS: true,
        supportsEMV: false,
        applePayExpress: false
    )

    internal static let defaultAnalyticsSettings = AnalyticsSettings(isEnabled: true)
    
    internal static let defaultThemeSettings = ThemeSettings()
    
    fileprivate static func loadConfiguration() -> DemoAppSettings {
        let persistedConfiguration = UserDefaults.standard.data(forKey: defaultsKey)
            .flatMap { try? JSONDecoder().decode(DemoAppSettings.self, from: $0) }

        // Apply external configuration from launch arguments (passed by e2e tests via Base64-encoded JSON)
        let externalConfiguration = ExternalConfigurationReader.readFromLaunchArguments()
        var config = resolveConfiguration(persisted: persistedConfiguration, external: externalConfiguration)

        switch CommandLine.arguments.first {
        case "SG":
            config.countryCode = "SG"
            config.currencyCode = "SGD"
        default:
            return config
        }
        return config
    }

    internal static func resolveConfiguration(
        persisted: DemoAppSettings?,
        external: ExternalConfiguration?,
        default defaultConfiguration: DemoAppSettings = DemoAppSettings.defaultConfiguration
    ) -> DemoAppSettings {
        if CommandLine.arguments.contains("-config") {
            return external.map { defaultConfiguration.applying($0) } ?? defaultConfiguration
        }
        return external.map { defaultConfiguration.applying($0) } ?? persisted ?? defaultConfiguration
    }
    
    fileprivate static func saveConfiguration(_ configuration: DemoAppSettings) {
        // Skip saving when launched with external config (e2e tests) to prevent test pollution
        guard !CommandLine.arguments.contains("-config") else { return }
        if let configurationData = try? JSONEncoder().encode(configuration) {
            UserDefaults.standard.setValue(configurationData, forKey: defaultsKey)
        }
    }

    internal var cardConfiguration: CardConfiguration {
        CardConfiguration()
            .showCardholderName(cardSettings.showCardholderName)
            .showStorePaymentMethod(cardSettings.showStorePaymentMethod)
            .showSecurityCode(cardSettings.showSecurityCode)
            .showCardScanner(cardSettings.showCardScanner)
            .koreanAuthenticationVisibility(cardSettings.koreanAuthenticationVisibility)
            .socialSecurityNumberVisibility(cardSettings.socialSecurityNumberVisibility)
            .showSecurityCodeForStoredCard(cardSettings.showSecurityCodeForStoredCard)
            .installmentConfiguration(installmentConfiguration)
            .billingAddressMode(cardSettings.billingAddress.billingAddressMode)
    }

    internal var dropInConfiguration: DropInConfiguration {
        var dropInConfiguration = DropInConfiguration()
            .hideStoredPaymentMethods(dropInSettings.hideStoredPaymentMethods)
            .startWithLastStoredPaymentMethod(dropInSettings.startWithLastStoredPaymentMethod)
        dropInConfiguration.theme = themeSettings.checkoutTheme
        return dropInConfiguration
    }

    internal var addressCallbacks: AddressCallbacks? {
        cardSettings.billingAddress.addressCallbacks
    }

    internal func applePayConfiguration(using request: PKPaymentRequest) throws -> ApplePayConfiguration {
        try ApplePayConfiguration(paymentRequest: request)
            .allowOnboarding(applePaySettings.allowOnboarding)
    }

    internal var analyticsConfiguration: AnalyticsConfiguration {
        AnalyticsConfiguration(
            isEnabled: ConfigurationConstants.current.analyticsSettings.isEnabled
        )
    }

}

private extension BillingAddressModeDemoSetting {
    var billingAddressMode: BillingAddressMode {
        func cardBrands(_ rawValues: Set<String>) -> Set<CardBrand> {
            Set(rawValues.map { CardBrand(rawValue: $0) })
        }

        switch self {
        case let .lookup(hideForCardBrands), let .lookupMapKit(hideForCardBrands):
            return .lookup(hideForCardBrands: cardBrands(hideForCardBrands))
        case let .full(supportedCountryCodes, hideForCardBrands):
            return .full(
                supportedCountryCodes: supportedCountryCodes,
                hideForCardBrands: cardBrands(hideForCardBrands)
            )
        case let .postalCode(hideForCardBrands):
            return .postalCode(hideForCardBrands: cardBrands(hideForCardBrands))
        case .none:
            return .none
        }
    }

    var addressCallbacks: AddressCallbacks? {
        switch self {
        case .lookup:
            let provider = DemoAddressLookupProvider()
            return AddressCallbacks(onAddressLookup: { searchTerm in
                await provider.searchAsync(searchTerm)
            })
            .onAddressSelected { selected in
                try await provider.completeAsync(selected)
            }
        case .lookupMapKit:
            let provider = MapkitAddressLookupProvider()
            return AddressCallbacks(onAddressLookup: { searchTerm in
                await provider.searchAsync(searchTerm)
            })
        case .none, .postalCode, .full:
            return nil
        }
    }
}

internal extension PKPaymentRequest {
    
    static var demo: PKPaymentRequest {
        let amount = ConfigurationConstants.current.amount
        let decimalAmount = AmountFormatter.decimalAmount(
            amount.value,
            currencyCode: amount.currencyCode
        )

        let paymentRequest = PKPaymentRequest()
        paymentRequest.merchantIdentifier = ConfigurationConstants.current.applePaySettings.merchantIdentifier
        paymentRequest.countryCode = ConfigurationConstants.current.countryCode
        paymentRequest.currencyCode = amount.currencyCode
        paymentRequest.paymentSummaryItems = [
            PKPaymentSummaryItem(label: ConfigurationConstants.appName, amount: decimalAmount)
        ]
        paymentRequest.merchantCapabilities = ConfigurationConstants.current.applePaySettings.merchantCapabilities
        return paymentRequest
    }
    
    static var demoWithShippingFields: PKPaymentRequest {
        let amount = ConfigurationConstants.current.amount
        let decimalAmount = AmountFormatter.decimalAmount(
            amount.value,
            currencyCode: amount.currencyCode
        )

        let paymentRequest = PKPaymentRequest()
        paymentRequest.merchantIdentifier = ConfigurationConstants.current.applePaySettings.merchantIdentifier
        paymentRequest.countryCode = ConfigurationConstants.current.countryCode
        paymentRequest.currencyCode = amount.currencyCode
        paymentRequest.paymentSummaryItems = [
            PKPaymentSummaryItem(label: ConfigurationConstants.appName, amount: decimalAmount)
        ]
        paymentRequest.merchantCapabilities = ConfigurationConstants.current.applePaySettings.merchantCapabilities
        paymentRequest.shippingType = .delivery
        paymentRequest.requiredShippingContactFields = [.postalAddress]
        paymentRequest.requiredBillingContactFields = [.postalAddress]
        paymentRequest.shippingMethods = ConfigurationConstants.shippingMethods
        paymentRequest.supportsCouponCode = true
        return paymentRequest
    }
}
