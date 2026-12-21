//
// Copyright (c) 2025 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@testable import Adyen
@testable import AdyenActions
@testable import AdyenCheckout
@testable import AdyenComponents
@testable import AdyenDropIn
@testable import AdyenUI
import XCTest

final class CheckoutConfigurationTests: XCTestCase {
    
    var context: AdyenContext!
    
    override func setUp() {
        super.setUp()
        context = Dummy.context
    }
    
    override func tearDown() {
        context = nil
        super.tearDown()
    }

    // MARK: - Configuration Resolution Tests
    
    func testConfiguration_WithExistingConfiguration_ReturnsStoredConfiguration() throws {
        // Given
        var blikConfig = BasicComponentConfiguration()
        blikConfig.showsSubmitButton = false // Custom value
        
        let checkoutConfig = makeCheckoutConfiguration(
            configurations: [.payment(.blik): blikConfig]
        )
        let paymentMethod = try XCTUnwrap(createBLIKPaymentMethod())
        
        // When
        let resolvedConfig: BasicComponentConfiguration = try checkoutConfig.configuration(
            for: paymentMethod,
            defaultValue: BasicComponentConfiguration()
        )
        
        // Then - Should return the stored configuration with custom value
        XCTAssertFalse(resolvedConfig.showsSubmitButton, "Should use stored configuration value")
    }
    
    func testConfiguration_WithoutExistingConfiguration_ReturnsDefaultValue() throws {
        // Given
        let checkoutConfig = makeCheckoutConfiguration()
        let paymentMethod = try XCTUnwrap(createBLIKPaymentMethod())
        var defaultConfig = BasicComponentConfiguration()
        defaultConfig.showsSubmitButton = false // Custom default
        
        // When
        let resolvedConfig: BasicComponentConfiguration = try checkoutConfig.configuration(
            for: paymentMethod,
            defaultValue: defaultConfig
        )
        
        // Then - Should return the default value
        XCTAssertFalse(resolvedConfig.showsSubmitButton, "Should use default value")
    }
    
    func testConfiguration_AutoclosureNotEvaluatedWhenConfigExists() throws {
        // Given
        var blikConfig = BasicComponentConfiguration()
        blikConfig.showsSubmitButton = false
        
        let checkoutConfig = makeCheckoutConfiguration(
            configurations: [.payment(.blik): blikConfig]
        )
        let paymentMethod = try XCTUnwrap(createBLIKPaymentMethod())
        var defaultWasCalled = false
        
        // When
        let resolvedConfig: BasicComponentConfiguration = try checkoutConfig.configuration(
            for: paymentMethod,
            defaultValue: {
                defaultWasCalled = true
                return BasicComponentConfiguration()
            }()
        )
        
        // Then - Default should not be evaluated since config exists
        XCTAssertFalse(defaultWasCalled, "Autoclosure should not be evaluated when config exists")
        XCTAssertFalse(resolvedConfig.showsSubmitButton, "Should use stored config")
    }
    
    func testConfiguration_AutoclosureEvaluatedWhenConfigMissing() throws {
        // Given
        let checkoutConfig = makeCheckoutConfiguration()
        let paymentMethod = try XCTUnwrap(createBLIKPaymentMethod())
        var defaultWasCalled = false
        
        // When
        let _: BasicComponentConfiguration = try checkoutConfig.configuration(
            for: paymentMethod,
            defaultValue: {
                defaultWasCalled = true
                return BasicComponentConfiguration()
            }()
        )
        
        // Then - Default should be evaluated since no config exists
        XCTAssertTrue(defaultWasCalled, "Autoclosure should be evaluated when config is missing")
    }

    func test_checkoutConfiguration_withLocalizationProvider_shouldStoreProvider() {
        // Given
        let provider = CheckoutLocalizationProviderMock()

        // When
        let checkoutConfig = makeCheckoutConfiguration().localizationProvider(provider)

        // Then
        guard let storedProvider = checkoutConfig.localizationProvider as? CheckoutLocalizationProviderMock else {
            XCTFail("Localization provider should be stored on checkout configuration")
            return
        }

        XCTAssertTrue(storedProvider === provider)
    }

    // MARK: - Drop-in Configuration Tests

    func test_init_withDropInConfiguration_shouldExtractItFromDSL() throws {
        let sut = try CheckoutConfiguration(
            environment: .test,
            clientKey: Dummy.apiContext.clientKey
        ) {
            DropInConfiguration()
                .hideStoredPaymentMethods(true)
                .startWithLastStoredPaymentMethod(false)
        }

        XCTAssertTrue(sut.dropInConfiguration.hideStoredPaymentMethods)
        XCTAssertFalse(sut.dropInConfiguration.startWithLastStoredPaymentMethod)
    }

    func test_init_withMultipleDropInConfigurations_shouldUseLastValue() throws {
        let sut = try CheckoutConfiguration(
            environment: .test,
            clientKey: Dummy.apiContext.clientKey
        ) {
            DropInConfiguration()
                .hideStoredPaymentMethods(true)
                .startWithLastStoredPaymentMethod(true)
            DropInConfiguration()
                .startWithLastStoredPaymentMethod(false)
        }

        XCTAssertFalse(sut.dropInConfiguration.hideStoredPaymentMethods)
        XCTAssertFalse(sut.dropInConfiguration.startWithLastStoredPaymentMethod)
    }

    func test_init_withDropInAndComponentConfigurations_shouldStoreEachSeparately() throws {
        let sut = try CheckoutConfiguration(
            environment: .test,
            clientKey: Dummy.apiContext.clientKey
        ) {
            DropInConfiguration().hideStoredPaymentMethods(true)
            ACHDirectDebitConfiguration()
        }

        XCTAssertTrue(sut.dropInConfiguration.hideStoredPaymentMethods)
        XCTAssertEqual(sut.configurations.count, 1)
        XCTAssertNotNil(sut.configurations[.payment(.achDirectDebit)] as? ACHDirectDebitConfiguration)
    }

    func test_init_withInvalidApplePayConfiguration_shouldRethrowConfigurationErrorUnchanged() throws {
        let request = Dummy.createTestApplePayPaymentRequest()
        request.merchantIdentifier = ""

        XCTAssertThrowsError(
            try CheckoutConfiguration(
                environment: .test,
                clientKey: Dummy.apiContext.clientKey
            ) {
                try ApplePayConfiguration(paymentRequest: request)
            }
        ) { error in
            let checkoutError = error as? CheckoutError
            XCTAssertEqual(checkoutError?.code, .invalidConfiguration)
            XCTAssertEqual(checkoutError?.underlyingError as? ApplePayComponent.Error, .emptyMerchantIdentifier)
            XCTAssertEqual(checkoutError?.message, ApplePayComponent.Error.emptyMerchantIdentifier.localizedDescription)
        }
    }

    // MARK: - Configuration Builder Tests

    func test_init_withIfStatement_shouldIncludeConfigurationOnlyWhenConditionIsTrue() throws {
        for condition in [true, false] {
            let sut = try CheckoutConfiguration(
                environment: .test,
                clientKey: Dummy.apiContext.clientKey
            ) {
                ACHDirectDebitConfiguration()
                if condition {
                    DropInConfiguration().hideStoredPaymentMethods(true)
                }
            }

            XCTAssertEqual(sut.dropInConfiguration.hideStoredPaymentMethods, condition)
            XCTAssertNotNil(sut.configurations[.payment(.achDirectDebit)] as? ACHDirectDebitConfiguration)
        }
    }

    func test_init_withIfElseStatement_shouldUseConfigurationOfTakenBranch() throws {
        for condition in [true, false] {
            let sut = try CheckoutConfiguration(
                environment: .test,
                clientKey: Dummy.apiContext.clientKey
            ) {
                if condition {
                    DropInConfiguration().hideStoredPaymentMethods(true)
                } else {
                    DropInConfiguration().startWithLastStoredPaymentMethod(false)
                }
            }

            XCTAssertEqual(sut.dropInConfiguration.hideStoredPaymentMethods, condition)
            XCTAssertEqual(sut.dropInConfiguration.startWithLastStoredPaymentMethod, condition)
        }
    }

    func test_init_withMultipleConfigurationsInIfStatement_shouldIncludeAllOfThem() throws {
        let condition = true
        let sut = try CheckoutConfiguration(
            environment: .test,
            clientKey: Dummy.apiContext.clientKey
        ) {
            if condition {
                DropInConfiguration().hideStoredPaymentMethods(true)
                ACHDirectDebitConfiguration()
            }
        }

        XCTAssertTrue(sut.dropInConfiguration.hideStoredPaymentMethods)
        XCTAssertNotNil(sut.configurations[.payment(.achDirectDebit)] as? ACHDirectDebitConfiguration)
    }

    // MARK: - Legacy componentConfiguration Tests
    
    func testComponentConfiguration_WithExistingConfiguration_ReturnsConfiguration() throws {
        // Given
        var blikConfig = BasicComponentConfiguration()
        blikConfig.showsSubmitButton = false
        let checkoutConfig = makeCheckoutConfiguration(
            configurations: [.payment(.blik): blikConfig]
        )
        let paymentMethod = try XCTUnwrap(createBLIKPaymentMethod())
        
        // When
        let resolvedConfig: BasicComponentConfiguration = try checkoutConfig.configuration(
            for: paymentMethod,
            defaultValue: BasicComponentConfiguration()
        )
        
        // Then
        XCTAssertFalse(resolvedConfig.showsSubmitButton, "Should return the stored configuration")
    }
    
    // MARK: - Action Configuration Tests
    
    func testActionConfiguration_WithDefaultValue_ReturnsProvidedConfiguration() throws {
        // Given
        let threeDS2Config = try AuthenticationConfiguration()
            .requestorAppURL(XCTUnwrap(URL(string: "https://example.com")))
        
        let checkoutConfig = makeCheckoutConfiguration(
            configurations: [.action(.threeDS2): threeDS2Config]
        )
        
        // When
        let resolvedConfig: AuthenticationConfiguration = checkoutConfig.configuration(
            for: .threeDS2,
            defaultValue: AuthenticationConfiguration()
        )
        
        // Then - Should return the stored configuration
        XCTAssertEqual(resolvedConfig.componentType, .action(.threeDS2))
        XCTAssertEqual(resolvedConfig.requestorAppURL, URL(string: "https://example.com"))
    }
    
    func testActionConfiguration_WithDefaultValue_ReturnsDefaultWhenMissing() throws {
        // Given
        let checkoutConfig = makeCheckoutConfiguration()
        let defaultConfig = try AuthenticationConfiguration()
            .requestorAppURL(XCTUnwrap(URL(string: "https://default.com")))
        
        // When
        let resolvedConfig: AuthenticationConfiguration = checkoutConfig.configuration(
            for: .threeDS2,
            defaultValue: defaultConfig
        )
        
        // Then - Should return the default value
        XCTAssertEqual(resolvedConfig.componentType, .action(.threeDS2))
        XCTAssertEqual(resolvedConfig.requestorAppURL, URL(string: "https://default.com"))
    }
    
    func testActionConfiguration_Optional_ReturnsProvidedConfiguration() throws {
        // Given
        let threeDS2Config = try AuthenticationConfiguration()
            .requestorAppURL(XCTUnwrap(URL(string: "https://example.com")))
        
        let checkoutConfig = makeCheckoutConfiguration(
            configurations: [.action(.threeDS2): threeDS2Config]
        )
        
        // When
        let resolvedConfig: AuthenticationConfiguration? = checkoutConfig.configuration(for: .threeDS2)
        
        // Then - Should return the stored configuration
        XCTAssertNotNil(resolvedConfig)
        XCTAssertEqual(resolvedConfig?.componentType, .action(.threeDS2))
        XCTAssertEqual(resolvedConfig?.requestorAppURL, URL(string: "https://example.com"))
    }
    
    func testActionConfiguration_Optional_ReturnsNilWhenMissing() {
        // Given
        let checkoutConfig = makeCheckoutConfiguration()

        // When
        let resolvedConfig: AuthenticationConfiguration? = checkoutConfig.configuration(for: .threeDS2)
        
        // Then - Should return nil
        XCTAssertNil(resolvedConfig)
    }
    
    func testActionConfiguration_TwintConfiguration_ReturnsProvidedConfiguration() {
        // Given
        let twintConfig = TwintActionConfiguration(callbackAppScheme: "my-app")
            .maxIssuerNumber(39)
        
        let checkoutConfig = makeCheckoutConfiguration(
            configurations: [.action(.twint): twintConfig]
        )
        
        // When - Using defaultValue variant
        let resolvedConfig: TwintActionConfiguration = checkoutConfig.configuration(
            for: .twint,
            defaultValue: TwintActionConfiguration(callbackAppScheme: "default-app")
        )
        
        // Then
        XCTAssertEqual(resolvedConfig.componentType, .action(.twint))
        XCTAssertEqual(resolvedConfig.callbackAppScheme, "my-app")
        XCTAssertEqual(resolvedConfig.maxIssuerNumber, 39)
    }
    
    func testActionConfiguration_TwintConfiguration_Optional_ReturnsProvidedConfiguration() {
        // Given
        let twintConfig = TwintActionConfiguration(callbackAppScheme: "my-app")
            .maxIssuerNumber(39)
        
        let checkoutConfig = makeCheckoutConfiguration(
            configurations: [.action(.twint): twintConfig]
        )
        
        // When - Using optional variant
        let resolvedConfig: TwintActionConfiguration? = checkoutConfig.configuration(for: .twint)
        
        // Then
        XCTAssertNotNil(resolvedConfig)
        XCTAssertEqual(resolvedConfig?.callbackAppScheme, "my-app")
        XCTAssertEqual(resolvedConfig?.maxIssuerNumber, 39)
    }
    
    func testActionConfiguration_AutoclosureNotEvaluatedWhenConfigExists() {
        // Given
        let threeDS2Config = AuthenticationConfiguration()
        
        let checkoutConfig = makeCheckoutConfiguration(
            configurations: [.action(.threeDS2): threeDS2Config]
        )
        var defaultWasCalled = false
        
        // When
        let _: AuthenticationConfiguration = checkoutConfig.configuration(
            for: .threeDS2,
            defaultValue: {
                defaultWasCalled = true
                return AuthenticationConfiguration()
            }()
        )
        
        // Then - Default should not be evaluated since config exists
        XCTAssertFalse(defaultWasCalled, "Autoclosure should not be evaluated when config exists")
    }
    
    func testActionConfiguration_AutoclosureEvaluatedWhenConfigMissing() {
        // Given
        let checkoutConfig = makeCheckoutConfiguration()
        var defaultWasCalled = false
        
        // When
        let _: AuthenticationConfiguration = checkoutConfig.configuration(
            for: .threeDS2,
            defaultValue: {
                defaultWasCalled = true
                return AuthenticationConfiguration()
            }()
        )
        
        // Then - Default should be evaluated since no config exists
        XCTAssertTrue(defaultWasCalled, "Autoclosure should be evaluated when config is missing")
    }
    
    // MARK: - Helper Methods
    
    private func createBLIKPaymentMethod() -> BLIKPaymentMethodModel? {
        let dict: [String: Any] = [
            "type": "blik",
            "name": "BLIK"
        ]
        return try? AdyenCoder.decode(dict) as BLIKPaymentMethodModel
    }

    private func createApplePayPaymentMethod() -> ApplePayPaymentMethodModel? {
        try? AdyenCoder.decode(applePayDictionary) as ApplePayPaymentMethodModel
    }

    private func makeCheckoutConfiguration(
        configurations: [CheckoutComponentType: CheckoutComponentConfiguration] = [:]
    ) -> CheckoutConfiguration {
        CheckoutConfiguration(
            apiContext: Dummy.apiContext,
            analyticsApiContext: nil,
            analyticsConfiguration: .init(),
            configurations: configurations
        )
    }
}

private final class CheckoutLocalizationProviderMock: CheckoutLocalizationProvider {
    func localizedString(_ key: CheckoutLocalizationKey, locale: Locale) -> String? {
        nil
    }
}
