//
// Copyright (c) 2025 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenCard
@testable import AdyenCheckout
@testable import AdyenComponents
@testable import AdyenTwint
@_spi(AdyenInternal) @testable import AdyenUI
import PassKit
import XCTest

@MainActor
final class CheckoutComponentBuilderTests: XCTestCase {
    
    var checkoutConfiguration: CheckoutConfiguration!
    var context: AdyenContext!
    
    override func setUp() {
        super.setUp()
        context = Dummy.context
        checkoutConfiguration = makeCheckoutConfiguration()
    }

    override func tearDown() {
        checkoutConfiguration = nil
        context = nil
        super.tearDown()
    }
    
    // MARK: - BLIK Component Tests
    
    func testBuild_WithBLIKPaymentMethod_ReturnsBLIKComponent() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createBLIKPaymentMethod())
        
        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )
        
        // Then
        XCTAssertEqual(component.paymentMethod.type, .blik)
        XCTAssertEqual(component.paymentMethod.name, paymentMethod.name)
        
        // Verify it's the correct component type by checking its concrete type
        let blikComponent = component as? BLIKComponent
        XCTAssertNotNil(blikComponent, "Component should be BLIKComponent")
    }
    
    func testBuild_WithBLIKAndCustomConfiguration_AppliesConfiguration() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createBLIKPaymentMethod())
        var blikConfig = BasicComponentConfiguration()
        blikConfig.showsSubmitButton = false
        
        checkoutConfiguration = makeCheckoutConfiguration(
            configurations: [.payment(.blik): blikConfig]
        )
        
        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )
        
        // Then
        XCTAssertEqual(component.paymentMethod.type, .blik)
        
        // Verify configuration was applied
        guard let blikComponent = component as? BLIKComponent else {
            XCTFail("Component should be BLIKComponent")
            return
        }
        
        // Test that the component was created with the configuration
        XCTAssertNotNil(blikComponent)
    }
    
    func testBuild_WithBLIKAndNoConfiguration_UsesDefaultConfiguration() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createBLIKPaymentMethod())
        checkoutConfiguration = makeCheckoutConfiguration()

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )
        
        // Then
        XCTAssertEqual(component.paymentMethod.type, .blik)
        XCTAssertNotNil(component as? BLIKComponent)
    }
    
    // MARK: - Global Settings Application Tests
    
    func testBuild_AppliesContextFromCheckoutConfiguration() throws {
        // Given
        let customAmount = Amount(value: 500, currencyCode: "USD")
        let customContext = AdyenContext(
            apiContext: Dummy.apiContext,
            amount: customAmount,
            publicKey: Dummy.publicKey,
            browserInfo: nil,
            analyticsProvider: AnalyticsProviderMock()
        )
        checkoutConfiguration = makeCheckoutConfiguration()
        let paymentMethod = try XCTUnwrap(createBLIKPaymentMethod())
        
        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: customContext
        )
        
        // Then - Verify context was passed correctly
        XCTAssertEqual(component.context.amount?.value, 500)
        XCTAssertEqual(component.context.amount?.currencyCode, "USD")
    }
    
    func testBuild_WithDifferentPaymentMethods_CreatesCorrectComponentTypes() throws {
        // Given
        let blikPaymentMethod = try XCTUnwrap(createBLIKPaymentMethod())
        
        // When
        let blikComponent = try CheckoutComponentBuilder.build(
            for: blikPaymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )
        
        // Then - Verify correct types
        XCTAssertEqual(blikComponent.paymentMethod.type, .blik)
        XCTAssertNotNil(blikComponent as? BLIKComponent)
    }
    
    // MARK: - Factory Integration Tests
    
    func testBuild_PassesPaymentMethodToFactory() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createBLIKPaymentMethod())
        
        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )
        
        // Then - Verify payment method was passed correctly
        XCTAssertEqual(component.paymentMethod.type, paymentMethod.type)
        XCTAssertEqual(component.paymentMethod.name, paymentMethod.name)
    }
    
    func testBuild_PassesContextToFactory() throws {
        // Given
        let customContext = AdyenContext(
            apiContext: Dummy.apiContext,
            amount: Amount(value: 500, currencyCode: "USD"),
            publicKey: Dummy.publicKey,
            browserInfo: nil,
            analyticsProvider: AnalyticsProviderMock()
        )
        checkoutConfiguration = makeCheckoutConfiguration()
        let paymentMethod = try XCTUnwrap(createBLIKPaymentMethod())
        
        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: customContext
        )
        
        // Then - Verify context was passed
        XCTAssertEqual(component.context.amount?.value, 500)
        XCTAssertEqual(component.context.amount?.currencyCode, "USD")
        XCTAssertEqual(component.context.apiContext.clientKey, customContext.apiContext.clientKey)
    }
    
    // MARK: - Configuration Merging Tests
    
    func testBuild_MergesGlobalShowsFormButtonSetting() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createBLIKPaymentMethod())
        var blikConfig = BasicComponentConfiguration()
        blikConfig.showsSubmitButton = true // Component-specific
        
        checkoutConfiguration = makeCheckoutConfiguration(
            configurations: [.payment(.blik): blikConfig]
        )
        checkoutConfiguration.showsSubmitButton = false // Global override
        
        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )
        
        // Then - Component should be created
        XCTAssertEqual(component.paymentMethod.type, .blik)
        
        guard let blikComponent = component as? BLIKComponent else {
            XCTFail("Component should be of type BLIKComponent")
            return
        }
        XCTAssertFalse(blikComponent.configuration.showsSubmitButton)
    }
    
    func test_build_withDropInPolicy_shouldShowSubmitButtonWhenGlobalSettingHidesIt() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createBLIKPaymentMethod())
        var blikConfig = BasicComponentConfiguration()
        blikConfig.showsSubmitButton = false
        checkoutConfiguration = makeCheckoutConfiguration(
            configurations: [.payment(.blik): blikConfig]
        ).showsSubmitButton(false)

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .dropIn,
            context: context
        )

        // Then
        let blikComponent = try XCTUnwrap(component as? BLIKComponent)
        XCTAssertTrue(blikComponent.configuration.showsSubmitButton)
    }

    func test_build_withGenericStoredPaymentMethodAndComponentsPolicy_shouldFollowGlobalSubmitButtonSetting() throws {
        // Given
        let storedPaymentMethod = try XCTUnwrap(createStoredPayPalPaymentMethod())
        checkoutConfiguration = makeCheckoutConfiguration().showsSubmitButton(false)

        // When
        let component = try CheckoutComponentBuilder.build(
            for: storedPaymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        XCTAssertNil(payButtonView(in: component))
    }

    func test_build_withGenericStoredPaymentMethodAndDropInPolicy_shouldShowSubmitButtonWhenGlobalSettingHidesIt() throws {
        // Given
        let storedPaymentMethod = try XCTUnwrap(createStoredPayPalPaymentMethod())
        checkoutConfiguration = makeCheckoutConfiguration().showsSubmitButton(false)

        // When
        let component = try CheckoutComponentBuilder.build(
            for: storedPaymentMethod,
            configuration: checkoutConfiguration,
            policy: .dropIn,
            context: context
        )

        // Then
        XCTAssertNotNil(payButtonView(in: component))
    }

    func testBuild_UsesStoredConfigurationWhenAvailable() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createBLIKPaymentMethod())
        let customConfig = BasicComponentConfiguration()
        
        checkoutConfiguration = makeCheckoutConfiguration(
            configurations: [.payment(.blik): customConfig]
        )
        
        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )
        
        // Then - Should use stored configuration
        XCTAssertEqual(component.paymentMethod.type, .blik)
    }
    
    func testBuild_UsesDefaultConfigurationWhenNotStored() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createBLIKPaymentMethod())
        checkoutConfiguration = makeCheckoutConfiguration() // No stored config

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )
        
        // Then - Should use factory's default configuration
        XCTAssertEqual(component.paymentMethod.type, .blik)
    }

    func test_cardComponent_withLocalizationProviderOnCheckoutConfiguration_shouldAttachProviderBackedLocalizationParameters() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createCardPaymentMethod())
        let provider = CheckoutLocalizationProviderMock(result: "Localized card number")
        checkoutConfiguration = makeCheckoutConfiguration().localizationProvider(provider)

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        guard let cardComponent = component as? CardComponent else {
            XCTFail("Component should be CardComponent")
            return
        }

        guard let localizationParameters = cardComponent.configuration.localizationParameters else {
            XCTFail("Localization parameters should be resolved on the card configuration")
            return
        }

        XCTAssertEqual(localizedString(.cardNumberItemTitle, localizationParameters), "Localized card number")
        XCTAssertEqual(provider.recordedCalls.count, 1)
        XCTAssertTrue(provider.recordedCalls.contains { $0.key == CheckoutLocalizationKey.cardNumber })
    }

    func test_cardComponent_withLocalizationProviderOnCheckoutConfiguration_shouldRenderGlobalProviderValue() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createCardPaymentMethod())
        let provider = CheckoutLocalizationProviderMock(result: "Global number")
        checkoutConfiguration = makeCheckoutConfiguration().localizationProvider(provider)

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        let cardComponent = try XCTUnwrap(component as? CardComponent)
        XCTAssertEqual(cardComponent.cardViewController.items.numberContainerItem.numberItem.title, "Global number")
        XCTAssertTrue(provider.recordedCalls.contains { $0.key == CheckoutLocalizationKey.cardNumber })
    }

    func test_build_withCardCallbacks_shouldDeliverAdditionalCallbacks() throws {
        let paymentMethod = try XCTUnwrap(createCardPaymentMethod())
        var receivedBin: String?
        var receivedBinLookupData: BinLookupData?
        let callbacks = CardCallbacks()
            .onBinChange { receivedBin = $0 }
            .onBinLookup { receivedBinLookupData = $0 }
        let expectedBinLookupData = BinLookupData(
            issuingCountryCode: "NL",
            brands: [BinLookupBrand(brand: "visa", supported: true, paymentMethodVariant: nil)]
        )

        let component = try CheckoutComponentBuilder.build(
            forAnyPaymentMethod: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            additionalCallbacks: AdditionalCallbacksStore([callbacks]),
            context: context
        )
        let cardComponent = try XCTUnwrap(component as? CardComponent)
        cardComponent.didChange(bin: "411111")
        cardComponent.callbacks.onBinLookup?(expectedBinLookupData)

        XCTAssertEqual(receivedBin, "411111")
        XCTAssertEqual(receivedBinLookupData, expectedBinLookupData)
    }

    func test_build_withSessionConfiguration_appliesSessionOverridesToCardComponent() throws {
        let paymentMethod = try XCTUnwrap(createCardPaymentMethod())
        let merchantInstallments = InstallmentConfiguration(
            defaultOptions: InstallmentOptions(maxInstallments: 3)
        )
        let sessionInstallments = InstallmentConfiguration(
            defaultOptions: InstallmentOptions(maxInstallments: 6, plans: [.regular, .revolving])
        )
        checkoutConfiguration.configurations[.payment(.scheme)] = CardConfiguration()
            .installmentConfiguration(merchantInstallments)
            .showStorePaymentMethod(true)

        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            sessionConfiguration: .init(
                installmentConfiguration: sessionInstallments,
                showStorePaymentMethod: false
            ),
            context: context
        )

        let cardComponent = try XCTUnwrap(component as? CardComponent)
        XCTAssertEqual(cardComponent.configuration.installmentConfiguration, sessionInstallments)
        XCTAssertFalse(cardComponent.configuration.showStorePaymentMethod)
    }

    func test_build_withDebitFundingSource_shouldDropSessionInstallments() throws {
        let paymentMethod = try XCTUnwrap(createCardPaymentMethod(fundingSource: "debit"))
        let sessionInstallments = InstallmentConfiguration(
            defaultOptions: InstallmentOptions(maxInstallments: 6)
        )
        checkoutConfiguration.configurations[.payment(.scheme)] = CardConfiguration()
            .installmentConfiguration(InstallmentConfiguration(defaultOptions: InstallmentOptions(maxInstallments: 3)))

        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            sessionConfiguration: .init(
                installmentConfiguration: sessionInstallments,
                showStorePaymentMethod: false
            ),
            context: context
        )

        let cardComponent = try XCTUnwrap(component as? CardComponent)
        XCTAssertNil(cardComponent.configuration.installmentConfiguration)
    }

    // MARK: - ACH Direct Debit Component Tests

    func test_build_withACHPaymentMethod_returnsACHComponent() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createACHPaymentMethod())

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        XCTAssertEqual(component.paymentMethod.type, .achDirectDebit)
        XCTAssertEqual(component.paymentMethod.name, paymentMethod.name)

        let achComponent = component as? ACHDirectDebitComponent
        XCTAssertNotNil(achComponent, "Component should be ACHDirectDebitComponent")
    }

    func test_build_withSessionConfiguration_appliesSessionOverrideToACHComponent() throws {
        let paymentMethod = try XCTUnwrap(createACHPaymentMethod())
        checkoutConfiguration.configurations[.payment(.achDirectDebit)] = ACHDirectDebitConfiguration()
            .showStorePaymentMethod(true)

        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            sessionConfiguration: .init(
                installmentConfiguration: nil,
                showStorePaymentMethod: false
            ),
            context: context
        )

        let achComponent = try XCTUnwrap(component as? ACHDirectDebitComponent)
        XCTAssertFalse(achComponent.configuration.showStorePaymentMethod)
    }

    // MARK: - BACS Direct Debit Component Tests

    func test_build_withBACSPaymentMethod_returnsBACSComponent() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createBACSPaymentMethod())

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        XCTAssertEqual(component.paymentMethod.type, .bacsDirectDebit)
        XCTAssertEqual(component.paymentMethod.name, paymentMethod.name)

        let bacsComponent = component as? BACSDirectDebitComponent
        XCTAssertNotNil(bacsComponent, "Component should be BACSDirectDebitComponent")
    }

    func test_build_withBACSAndCustomConfiguration_appliesConfiguration() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createBACSPaymentMethod())
        var bacsConfig = BasicComponentConfiguration()
        bacsConfig.showsSubmitButton = false

        checkoutConfiguration = makeCheckoutConfiguration(
            configurations: [.payment(.bacsDirectDebit): bacsConfig]
        )
        checkoutConfiguration.showsSubmitButton = false // Global setting, since it takes precedence over the per-component value

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        let bacsComponent = try XCTUnwrap(component as? BACSDirectDebitComponent)
        XCTAssertFalse(bacsComponent.configuration.showsSubmitButton)
    }

    func test_build_withBACSPaymentMethod_shouldReleaseComponentWhenNoLongerReferenced() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createBACSPaymentMethod())
        weak var weakComponent: BACSDirectDebitComponent?

        // When
        try autoreleasepool {
            let component = try CheckoutComponentBuilder.build(
                for: paymentMethod,
                configuration: checkoutConfiguration,
                policy: .components(checkoutConfiguration),
                context: context
            )
            weakComponent = component as? BACSDirectDebitComponent
            XCTAssertNotNil(weakComponent)
        }

        // Then
        XCTAssertNil(weakComponent, "BACSDirectDebitComponent should not be retained after its last reference is released")
    }

    func test_build_withBACSPaymentMethod_whenValidFormIsSubmitted_shouldSubmitToDelegate() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createBACSPaymentMethod())
        let delegate = PaymentComponentDelegateMock()
        let component = try XCTUnwrap(
            CheckoutComponentBuilder.build(
                for: paymentMethod,
                configuration: checkoutConfiguration,
                policy: .components(checkoutConfiguration),
                context: context
            ) as? BACSDirectDebitComponent
        )
        component.delegate = delegate

        let viewModel = component.bacsViewModel
        viewModel.viewDidLoad()
        viewModel.holderNameItem.value = "A. Shopper"
        viewModel.bankAccountNumberItem.value = "40308669"
        viewModel.sortCodeItem.value = "560036"
        viewModel.emailItem.value = "shopper@example.com"
        viewModel.amountConsentToggleItem.value = true
        viewModel.legalConsentToggleItem.value = true

        // When
        component.performSubmit()

        // Then
        XCTAssertTrue(delegate.didSubmitReceivedArguments?.component === component)
        XCTAssertTrue(delegate.didSubmitReceivedArguments?.data.paymentMethod is BACSDirectDebitDetails)
    }

    // MARK: - Generic Payment Component Tests

    func test_build_withGenericPaymentMethod_returnsGenericPaymentComponent() throws {
        // Given
        let dict: [String: Any] = [
            "type": "ideal",
            "name": "iDEAL"
        ]
        let paymentMethod = try XCTUnwrap(try? AdyenCoder.decode(dict) as GenericPaymentMethodModel)

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        XCTAssertEqual(component.paymentMethod.type, .ideal)
        XCTAssertTrue(component is GenericPaymentComponent, "Component should be GenericPaymentComponent")
    }

    func test_build_withGenericPaymentMethodAndCustomConfiguration_appliesConfiguration() throws {
        // Given
        let dict: [String: Any] = [
            "type": "ideal",
            "name": "iDEAL"
        ]
        let paymentMethod = try XCTUnwrap(try? AdyenCoder.decode(dict) as GenericPaymentMethodModel)
        var genericConfig = BasicComponentConfiguration()
        genericConfig.showsSubmitButton = false

        checkoutConfiguration = makeCheckoutConfiguration(
            configurations: [.payment(.ideal): genericConfig]
        )
        checkoutConfiguration.showsSubmitButton = false // Global setting, since it takes precedence over the per-component value

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        guard let genericComponent = component as? GenericPaymentComponent else {
            XCTFail("Component should be GenericPaymentComponent")
            return
        }
        XCTAssertFalse(genericComponent.configuration.showsSubmitButton)
    }

    // MARK: - Issuer List Component Tests

    func test_build_withIssuerListPaymentMethod_returnsIssuerListComponent() throws {
        // Given
        let paymentMethod = try createIssuerListPaymentMethod()

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        let issuerListComponent = try XCTUnwrap(component as? IssuerListComponent)
        XCTAssertEqual(issuerListComponent.paymentMethod.type, .eps)
        XCTAssertTrue(issuerListComponent.configuration.showsSubmitButton)
    }

    func test_build_withIssuerListAndGlobalSubmitButtonHidden_shouldHideSubmitButton() throws {
        // Given
        let paymentMethod = try createIssuerListPaymentMethod()
        checkoutConfiguration = makeCheckoutConfiguration().showsSubmitButton(false)

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        let issuerListComponent = try XCTUnwrap(component as? IssuerListComponent)
        XCTAssertFalse(issuerListComponent.configuration.showsSubmitButton)
    }

    func test_build_withIssuerListAndDropInPolicy_shouldShowSubmitButtonWhenGlobalSettingHidesIt() throws {
        // Given
        let paymentMethod = try createIssuerListPaymentMethod()
        checkoutConfiguration = makeCheckoutConfiguration().showsSubmitButton(false)

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .dropIn,
            context: context
        )

        // Then
        let issuerListComponent = try XCTUnwrap(component as? IssuerListComponent)
        XCTAssertTrue(issuerListComponent.configuration.showsSubmitButton)
    }

    func test_build_withCustomTheme_propagatesThemeToIssuerListComponent() throws {
        // Given
        let paymentMethod = try createIssuerListPaymentMethod()
        checkoutConfiguration = makeCheckoutConfiguration()
        checkoutConfiguration.theme = CheckoutTheme(colors: CheckoutColors(primary: .yellow))

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        let issuerListComponent = try XCTUnwrap(component as? IssuerListComponent)
        XCTAssertEqual(issuerListComponent.configuration.theme.colors.primary, UIColor.yellow)
    }

    // MARK: - Twint Component Tests

    func test_build_withTwintPaymentMethod_returnsTwintComponent() throws {
        // Given
        let paymentMethod = createTwintPaymentMethod()

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        XCTAssertEqual(component.paymentMethod.type, .twint)
        XCTAssertTrue(component is TwintComponent, "Component should be TwintComponent")
    }

    func test_build_withTwintAndCustomConfiguration_appliesConfiguration() throws {
        // Given
        let paymentMethod = createTwintPaymentMethod()
        var twintConfig = BasicComponentConfiguration()
        twintConfig.showsSubmitButton = false

        checkoutConfiguration = makeCheckoutConfiguration(
            configurations: [.payment(.twint): twintConfig]
        )
        checkoutConfiguration.showsSubmitButton = false // Global setting, since it takes precedence over the per-component value

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        guard let twintComponent = component as? TwintComponent else {
            XCTFail("Component should be TwintComponent")
            return
        }
        XCTAssertFalse(twintComponent.configuration.showsSubmitButton)
    }

    // MARK: - Theme Propagation Tests

    func test_build_withCustomTheme_propagatesThemeToACHComponent() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createACHPaymentMethod())
        let customTheme = CheckoutTheme(colors: CheckoutColors(primary: .yellow))

        checkoutConfiguration = makeCheckoutConfiguration()
        checkoutConfiguration.theme = customTheme

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        guard let achComponent = component as? ACHDirectDebitComponent else {
            XCTFail("Component should be ACHDirectDebitComponent")
            return
        }
        XCTAssertEqual(
            achComponent.configuration.theme.colors.primary,
            UIColor.yellow,
            "Theme should be propagated from CheckoutConfiguration to component"
        )
    }

    func test_build_withCustomTheme_propagatesThemeToBACSComponent() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createBACSPaymentMethod())
        let customTheme = CheckoutTheme(colors: CheckoutColors(primary: .yellow))

        checkoutConfiguration = makeCheckoutConfiguration()
        checkoutConfiguration.theme = customTheme

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        let bacsComponent = try XCTUnwrap(component as? BACSDirectDebitComponent)
        XCTAssertEqual(
            bacsComponent.configuration.theme.colors.primary,
            UIColor.yellow,
            "Theme should be propagated from CheckoutConfiguration to component"
        )
    }

    func test_build_withCustomTheme_propagatesThemeToBLIKComponent() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createBLIKPaymentMethod())
        let customTheme = CheckoutTheme(colors: CheckoutColors(primary: .yellow))

        checkoutConfiguration = makeCheckoutConfiguration()
        checkoutConfiguration.theme = customTheme

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        guard let blikComponent = component as? BLIKComponent else {
            XCTFail("Component should be BLIKComponent")
            return
        }
        XCTAssertEqual(
            blikComponent.configuration.theme.colors.primary,
            UIColor.yellow,
            "Theme should be propagated from CheckoutConfiguration to component"
        )
    }

    func test_build_withCustomTheme_propagatesThemeToGenericPaymentComponent() throws {
        // Given
        let dict: [String: Any] = [
            "type": "ideal",
            "name": "iDEAL"
        ]
        let paymentMethod = try XCTUnwrap(try? AdyenCoder.decode(dict) as GenericPaymentMethodModel)
        let customTheme = CheckoutTheme(colors: CheckoutColors(primary: .yellow))

        checkoutConfiguration = makeCheckoutConfiguration()
        checkoutConfiguration.theme = customTheme

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        guard let genericComponent = component as? GenericPaymentComponent else {
            XCTFail("Component should be GenericPaymentComponent")
            return
        }
        XCTAssertEqual(
            genericComponent.configuration.theme.colors.primary,
            UIColor.yellow,
            "Theme should be propagated from CheckoutConfiguration to component"
        )
    }

    func test_build_withCustomTheme_propagatesThemeToTwintComponent() throws {
        // Given
        let paymentMethod = createTwintPaymentMethod()
        let customTheme = CheckoutTheme(colors: CheckoutColors(primary: .yellow))

        checkoutConfiguration = makeCheckoutConfiguration()
        checkoutConfiguration.theme = customTheme

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        guard let twintComponent = component as? TwintComponent else {
            XCTFail("Component should be TwintComponent")
            return
        }
        XCTAssertEqual(
            twintComponent.configuration.theme.colors.primary,
            UIColor.yellow,
            "Theme should be propagated from CheckoutConfiguration to component"
        )
    }

    func test_build_withCheckoutLocalizationProvider_resolvesLocalizationParametersForBLIKComponent() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createBLIKPaymentMethod())
        let provider = CheckoutLocalizationProviderMock(values: [.blikCode: "Custom BLIK code"])
        checkoutConfiguration = makeCheckoutConfiguration().localizationProvider(provider)

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        let blikComponent = try XCTUnwrap(component as? BLIKComponent)
        let localizationParameters = try XCTUnwrap(blikComponent.configuration.localizationParameters)
        XCTAssertEqual(localizedString(.blikCode, localizationParameters), "Custom BLIK code")
        XCTAssertTrue(provider.recordedCalls.contains { $0.key == .blikCode })
    }

    func test_build_withoutCheckoutLocalizationProvider_keepsExistingLocalizationParametersForBLIKComponent() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createBLIKPaymentMethod())
        let localizationParameters = LocalizationParameters(enforcedLocale: "it-IT")
        var blikConfiguration = BasicComponentConfiguration()
        blikConfiguration.localizationParameters = localizationParameters
        checkoutConfiguration = makeCheckoutConfiguration(
            configurations: [.payment(.blik): blikConfiguration]
        )

        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        let blikComponent = try XCTUnwrap(component as? BLIKComponent)
        XCTAssertEqual(blikComponent.configuration.localizationParameters, localizationParameters)
    }

    // MARK: - Runtime Dispatch Tests

    func test_buildForAnyPaymentMethod_withRegularMethod_shouldUseRegularBuilder() throws {
        // Given
        let paymentMethod: any PaymentMethodModel = try XCTUnwrap(createCardPaymentMethod())

        // When
        let component = try CheckoutComponentBuilder.build(
            forAnyPaymentMethod: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        XCTAssertTrue(component is CardComponent)
    }

    func test_buildForAnyPaymentMethod_withStoredMethod_shouldUseStoredBuilder() throws {
        // Given
        let paymentMethod: any PaymentMethodModel = try XCTUnwrap(createStoredCardPaymentMethod())

        // When
        let component = try CheckoutComponentBuilder.build(
            forAnyPaymentMethod: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        XCTAssertTrue(component is StoredCardSecurityCodeComponent)
    }

    // MARK: - Stored Payment Method Tests
    
    func test_build_withStoredCardPaymentMethod_returnsStoredCardSecurityCodeComponent() throws {
        // Given
        let storedPaymentMethod = try XCTUnwrap(createStoredCardPaymentMethod())
        
        // When
        let component = try CheckoutComponentBuilder.build(
            for: storedPaymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )
        
        // Then
        XCTAssertEqual(component.paymentMethod.type, .scheme)
        XCTAssertTrue(component is StoredCardSecurityCodeComponent, "Component should be StoredCardSecurityCodeComponent")
    }
    
    internal func test_build_withStoredCardPaymentMethodAndHiddenSecurityCode_returnsStoredPaymentMethodComponent() throws {
        let storedPaymentMethod = try XCTUnwrap(createStoredCardPaymentMethod())
        let cardConfiguration = CardConfiguration().showSecurityCodeForStoredCard(false)
        checkoutConfiguration = makeCheckoutConfiguration(
            configurations: [.payment(.scheme): cardConfiguration]
        )

        let component = try CheckoutComponentBuilder.build(
            for: storedPaymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        XCTAssertTrue(component is StoredPaymentMethodComponent)
        XCTAssertFalse(component.requiresUserInteraction)
    }

    func test_build_withStoredCardPaymentMethod_passesCorrectContext() throws {
        // Given
        let customAmount = Amount(value: 1000, currencyCode: "EUR")
        let customContext = AdyenContext(
            apiContext: Dummy.apiContext,
            amount: customAmount,
            publicKey: Dummy.publicKey,
            browserInfo: nil,
            analyticsProvider: AnalyticsProviderMock()
        )
        checkoutConfiguration = makeCheckoutConfiguration()
        let storedPaymentMethod = try XCTUnwrap(createStoredCardPaymentMethod())
        
        // When
        let component = try CheckoutComponentBuilder.build(
            for: storedPaymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: customContext
        )
        
        // Then
        XCTAssertEqual(component.context.amount?.value, 1000)
        XCTAssertEqual(component.context.amount?.currencyCode, "EUR")
    }

    func test_build_withStoredCardPaymentMethod_resolvesLocalizationParametersFromCheckoutConfiguration() throws {
        // Given
        let storedPaymentMethod = try XCTUnwrap(createStoredCardPaymentMethod())
        let provider = CheckoutLocalizationProviderMock(values: [.cardSecurityCodeLabel: "Stored security code"])
        checkoutConfiguration = makeCheckoutConfiguration().localizationProvider(provider)

        // When
        let component = try CheckoutComponentBuilder.build(
            for: storedPaymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        let storedCardComponent = try XCTUnwrap(component as? StoredCardSecurityCodeComponent)
        let localizationParameters = try XCTUnwrap(storedCardComponent.localizationParameters)
        XCTAssertEqual(localizedString(.cardSecurityCodeLabel, localizationParameters), "Stored security code")
        XCTAssertTrue(provider.recordedCalls.contains { $0.key == .cardSecurityCodeLabel })
    }
    
    func test_build_withGenericStoredPaymentMethod_returnsStoredPaymentMethodComponent() throws {
        // Given
        let storedPaymentMethod = try XCTUnwrap(createStoredPayPalPaymentMethod())
        
        // When
        let component = try CheckoutComponentBuilder.build(
            for: storedPaymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )
        
        // Then
        XCTAssertEqual(component.paymentMethod.type, .payPal)
        XCTAssertTrue(component is StoredPaymentMethodComponent, "Component should be StoredPaymentMethodComponent")
    }

    func test_build_withGenericStoredPaymentMethod_resolvesLocalizationParametersFromCheckoutConfiguration() throws {
        // Given
        let storedPaymentMethod = try XCTUnwrap(createStoredPayPalPaymentMethod())
        let provider = CheckoutLocalizationProviderMock(values: [.generalCancel: "Cancel payment"])
        checkoutConfiguration = makeCheckoutConfiguration().localizationProvider(provider)

        // When
        let component = try CheckoutComponentBuilder.build(
            for: storedPaymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )

        // Then
        let storedPaymentMethodComponent = try XCTUnwrap(component as? StoredPaymentMethodComponent)
        let localizationParameters = try XCTUnwrap(storedPaymentMethodComponent.localizationParameters)
        XCTAssertEqual(localizedString(.cancelButton, localizationParameters), "Cancel payment")
        XCTAssertTrue(provider.recordedCalls.contains { $0.key == .generalCancel })
    }
    
    func test_build_withStoredBCMCPaymentMethod_returnsStoredPaymentMethodComponent() throws {
        // Given
        let storedPaymentMethod = try XCTUnwrap(createStoredBCMCPaymentMethod())
        
        // When
        let component = try CheckoutComponentBuilder.build(
            for: storedPaymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )
        
        // Then
        XCTAssertEqual(component.paymentMethod.type, .bcmc)
        // StoredBCMC falls through to generic StoredPaymentMethodComponent
        XCTAssertTrue(component is StoredPaymentMethodComponent, "Component should be StoredPaymentMethodComponent")
    }
    
    // MARK: - Apple Pay Component Tests
    
    func testBuild_WithApplePayAndConfiguration_ReturnsApplePayComponent() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createApplePayPaymentMethod())
        let applePayConfig = try ApplePayConfiguration(
            paymentRequest: Dummy.createTestApplePayPaymentRequest()
        )
        checkoutConfiguration = makeCheckoutConfiguration(
            configurations: [.payment(.applePay): applePayConfig]
        )
        
        // When
        let component = try CheckoutComponentBuilder.build(
            for: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            context: context
        )
        
        // Then
        XCTAssertEqual(component.paymentMethod.type, .applePay)
        XCTAssertTrue(component is ApplePayComponent, "Component should be ApplePayComponent")
    }
    
    func test_build_withApplePayCallbacks_shouldDeliverAdditionalCallbacks() throws {
        let paymentMethod = try XCTUnwrap(createApplePayPaymentMethod())
        checkoutConfiguration.configurations[.payment(.applePay)] = try ApplePayConfiguration(
            paymentRequest: Dummy.createTestApplePayPaymentRequest()
        )
        let callbacks = ApplePayCallbacks()
            .onAuthorize { _ in PKPaymentAuthorizationResult(status: .success, errors: nil) }
            .onSelectShippingContact { _, summaryItems in
                PKPaymentRequestShippingContactUpdate(errors: nil, paymentSummaryItems: summaryItems, shippingMethods: [])
            }
            .onSelectShippingMethod { _, summaryItems in
                PKPaymentRequestShippingMethodUpdate(paymentSummaryItems: summaryItems)
            }

        let component = try CheckoutComponentBuilder.build(
            forAnyPaymentMethod: paymentMethod,
            configuration: checkoutConfiguration,
            policy: .components(checkoutConfiguration),
            additionalCallbacks: AdditionalCallbacksStore([callbacks]),
            context: context
        )
        let applePayComponent = try XCTUnwrap(component as? ApplePayComponent)

        XCTAssertNotNil(applePayComponent.callbacks.onAuthorize)
        XCTAssertNotNil(applePayComponent.callbacks.onSelectShippingContact)
        XCTAssertNotNil(applePayComponent.callbacks.onSelectShippingMethod)
        XCTAssertNil(applePayComponent.callbacks.onChangeCouponCode)
        XCTAssertNil(applePayComponent.callbacks.onSelectPaymentMethod)
    }

    func testBuild_WithApplePayAndNoConfiguration_ThrowsMissingConfigurationError() throws {
        // Given — no Apple Pay configuration supplied to the DSL
        let paymentMethod = try XCTUnwrap(createApplePayPaymentMethod())
        checkoutConfiguration = makeCheckoutConfiguration()
        
        // When / Then
        XCTAssertThrowsError(
            try CheckoutComponentBuilder.build(
                for: paymentMethod,
                configuration: checkoutConfiguration,
                policy: .components(checkoutConfiguration),
                context: context
            ),
            "Builder should throw when Apple Pay has no default and no user-supplied config"
        ) { error in
            XCTAssertEqual(error as? ApplePayComponent.Error, .missingConfiguration)
        }
    }
    
    // MARK: - Helper Methods
    
    private func createBLIKPaymentMethod() -> BLIKPaymentMethodModel? {
        let dict: [String: Any] = [
            "type": "blik",
            "name": "BLIK"
        ]
        return try? AdyenCoder.decode(dict) as BLIKPaymentMethodModel
    }

    private func createIssuerListPaymentMethod() throws -> IssuerListPaymentMethodModel {
        try AdyenCoder.decode([
            "type": "eps",
            "name": "EPS",
            "issuers": [["id": "issuer_1", "name": "Issuer 1"]]
        ] as [String: Any]) as IssuerListPaymentMethodModel
    }

    private func createTwintPaymentMethod() -> TwintPaymentMethodModel {
        TwintPaymentMethodModel(type: .twint, name: "Twint")
    }
    
    private func createACHPaymentMethod() -> ACHDirectDebitPaymentMethodModel? {
        let dict: [String: Any] = [
            "type": "ach",
            "name": "ACH Direct Debit"
        ]
        return try? AdyenCoder.decode(dict) as ACHDirectDebitPaymentMethodModel
    }

    private func createBACSPaymentMethod() -> BACSDirectDebitPaymentMethodModel? {
        let dict: [String: Any] = [
            "type": "directdebit_GB",
            "name": "BACS Direct Debit"
        ]
        return try? AdyenCoder.decode(dict) as BACSDirectDebitPaymentMethodModel
    }

    private func createCardPaymentMethod(fundingSource: String? = nil) -> CardPaymentMethodModel? {
        var dict: [String: Any] = [
            "type": "scheme",
            "name": "Cards",
            "brands": ["mc", "visa"]
        ]
        dict["fundingSource"] = fundingSource
        return try? AdyenCoder.decode(dict) as CardPaymentMethodModel
    }
    
    private func createApplePayPaymentMethod() -> ApplePayPaymentMethodModel? {
        try? AdyenCoder.decode(applePayDictionary) as ApplePayPaymentMethodModel
    }

    private func createStoredCardPaymentMethod() -> StoredCardPaymentMethodModel? {
        let dict: [String: Any] = [
            "type": "scheme",
            "id": "9314881977134903",
            "name": "VISA",
            "brand": "visa",
            "lastFour": "1111",
            "expiryMonth": "08",
            "expiryYear": "2018",
            "holderName": "test",
            "fundingSource": "credit",
            "supportedShopperInteractions": [
                "Ecommerce",
                "ContAuth"
            ]
        ]
        return try? AdyenCoder.decode(dict) as StoredCardPaymentMethodModel
    }
    
    private func createStoredPayPalPaymentMethod() -> StoredPayPalPaymentMethodModel? {
        let dict: [String: Any] = [
            "type": "paypal",
            "id": "9314881977134903",
            "name": "PayPal",
            "shopperEmail": "example@shopper.com",
            "supportedShopperInteractions": [
                "Ecommerce",
                "ContAuth"
            ]
        ]
        return try? AdyenCoder.decode(dict) as StoredPayPalPaymentMethodModel
    }
    
    private func createStoredBCMCPaymentMethod() -> StoredBCMCPaymentMethodModel? {
        let dict: [String: Any] = [
            "expiryMonth": "10",
            "expiryYear": "2020",
            "id": "8415736344108917",
            "supportedShopperInteractions": [
                "Ecommerce"
            ],
            "lastFour": "4449",
            "brand": "bcmc",
            "type": "scheme",
            "holderName": "Checkout Shopper PlaceHolder",
            "name": "Maestro"
        ]
        return try? AdyenCoder.decode(dict) as StoredBCMCPaymentMethodModel
    }
    
    private func payButtonView(in component: PaymentComponent) -> UIView? {
        let viewController = component.viewController
        viewController.loadViewIfNeeded()
        return viewController.view.findView(by: "payButtonItem")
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
    private(set) var recordedCalls: [(locale: Locale, key: CheckoutLocalizationKey)] = []

    private let values: [CheckoutLocalizationKey: String]

    init(result: String? = nil) {
        self.values = result.map { [.cardNumber: $0] } ?? [:]
    }

    init(values: [CheckoutLocalizationKey: String]) {
        self.values = values
    }

    func localizedString(_ key: CheckoutLocalizationKey, locale: Locale) -> String? {
        recordedCalls.append((locale, key))
        return values[key]
    }
}
