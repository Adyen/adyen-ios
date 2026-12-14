//
// Copyright (c) 2022 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenComponents
@testable import AdyenDropIn
@_spi(AdyenInternal) @testable import AdyenUI
import XCTest

@MainActor
class ACHDirectDebitComponentTests: XCTestCase {

    var context: AdyenContext!

    override func setUpWithError() throws {
        try super.setUpWithError()
        context = Dummy.context
    }

    override func tearDownWithError() throws {
        context = nil
        try super.tearDownWithError()
    }
    
    private var shopperInformation: PrefilledShopperInformation {
        let billingAddress = PostalAddressMocks.newYorkPostalAddress
        let deliveryAddress = PostalAddressMocks.losAngelesPostalAddress
        return .init(
            shopperName: ShopperName(firstName: "Katrina", lastName: "Del Mar"),
            emailAddress: "katrina@mail.com",
            phoneNumber: .init(value: "1234567890", callingCode: "+1"),
            billingAddress: billingAddress,
            deliveryAddress: deliveryAddress,
            socialSecurityNumber: "78542134370"
        )
    }

    func test_formItems_withCustomTableName_shouldUseLocalizedStrings() {
        let method = ACHDirectDebitPaymentMethodModel(type: .achDirectDebit, name: "test_name")

        var config = ACHDirectDebitConfiguration()
            .billingAddressCountryCodes(["US", "GB"])
        config.localizationParameters = LocalizationParameters(tableName: "AdyenUIHost", keySeparator: nil)
        let sut = ACHDirectDebitComponent(
            paymentMethod: method,
            context: context,
            configuration: config
        )
        
        XCTAssertEqual(sut.headerItem.text, localizedString(.achBankAccountTitle, sut.configuration.localizationParameters))
        
        XCTAssertEqual(sut.holderNameItem.title, localizedString(.achAccountHolderNameFieldTitle, sut.configuration.localizationParameters))
        XCTAssertEqual(sut.holderNameItem.placeholder, localizedString(.achAccountHolderNameFieldTitle, sut.configuration.localizationParameters))
        XCTAssertEqual(sut.holderNameItem.validationFailureMessage, localizedString(.achAccountHolderNameFieldInvalid, sut.configuration.localizationParameters))
        
        XCTAssertEqual(sut.bankAccountNumberItem.title, localizedString(.achAccountNumberFieldTitle, sut.configuration.localizationParameters))
        XCTAssertEqual(sut.bankAccountNumberItem.placeholder, localizedString(.achAccountNumberFieldTitle, sut.configuration.localizationParameters))
        XCTAssertEqual(sut.bankAccountNumberItem.validationFailureMessage, localizedString(.achAccountNumberFieldInvalid, sut.configuration.localizationParameters))
        
        XCTAssertEqual(sut.bankRoutingNumberItem.title, localizedString(.achAccountLocationFieldTitle, sut.configuration.localizationParameters))
        XCTAssertEqual(sut.bankRoutingNumberItem.placeholder, localizedString(.achAccountLocationFieldTitle, sut.configuration.localizationParameters))
        XCTAssertEqual(sut.bankRoutingNumberItem.validationFailureMessage, localizedString(.achAccountLocationFieldInvalid, sut.configuration.localizationParameters))
        
        XCTAssertEqual(sut.billingAddressItem.title, localizedString(.addressFieldTitle, sut.configuration.localizationParameters))
        XCTAssertEqual(sut.storeDetailsItem.title, localizedString(.storeDetailsLabel, sut.configuration.localizationParameters))

        XCTAssertEqual(sut.payButton.title, AmountAwarePaymentStringsPolicy.payButtonTitle(
            with: sut.context.amount,
            localizationParameters: sut.configuration.localizationParameters
        ))
    }
    
    func test_storeDetailsItem_withEnglishLocale_shouldShowGenericTitle() {
        let method = ACHDirectDebitPaymentMethodModel(type: .achDirectDebit, name: "test_name")
        var config = ACHDirectDebitConfiguration()
        config.localizationParameters = LocalizationParameters(enforcedLocale: "en-US")

        let sut = ACHDirectDebitComponent(paymentMethod: method, context: context, configuration: config)

        XCTAssertEqual(sut.storeDetailsItem.title, "Remember for next time")
    }

    func test_formItems_withCustomTheme_shouldApplyThemeStyling() throws {
        // Given - use TestTheme helper for distinctive, verifiable styling
        var configuration = ACHDirectDebitConfiguration().billingAddressCountryCodes(["US", "GB"])
        configuration.theme = TestTheme.distinctive()

        let paymentMethod = ACHDirectDebitPaymentMethodModel(type: .achDirectDebit, name: "Test name")
        let sut = ACHDirectDebitComponent(
            paymentMethod: paymentMethod,
            context: context,
            configuration: configuration
        )

        setupRootViewController(sut.viewController)
        wait(for: .milliseconds(300))

        // MARK: - Assert text fields use theme styling

        let prefix = "AdyenComponents.ACHDirectDebitComponent"
        try sut.viewController.assertTextFieldsUseTheme(
            [
                "\(prefix).holderNameItem",
                "\(prefix).bankAccountNumberItem",
                "\(prefix).bankRoutingNumberItem"
            ],
            style: TestTheme.expectedTextFieldStyle
        )

        // MARK: - Assert pay button uses theme styling

        try sut.viewController.assertButtonUsesTheme(
            "\(prefix).payButtonItem",
            style: TestTheme.expectedButtonStyle
        )
    }

    func test_billingAddressItem_withShopperInformation_shouldPrefillAddress() throws {
        // Given
        let method = ACHDirectDebitPaymentMethodModel(type: .achDirectDebit, name: "test_name")
        let config = ACHDirectDebitConfiguration()
            .shopperInformation(shopperInformation)
            .billingAddressCountryCodes(["US", "GB"])
        let sut = ACHDirectDebitComponent(
            paymentMethod: method,
            context: context,
            configuration: config
        )
        
        setupRootViewController(sut.viewController)

        // Then
        let view: UIView = sut.viewController.view
        
        let billingAddressView: FormAddressPickerItemView = try XCTUnwrap(view.findView(by: "AdyenComponents.ACHDirectDebitComponent.billingAddressItem"))
        let expectedBillingAddress = shopperInformation.billingAddress
        let billingAddress = billingAddressView.item.value
        XCTAssertEqual(expectedBillingAddress, billingAddress)
    }
    
    func test_title_shouldUseUppercasedPaymentMethodName() {
        let method = ACHDirectDebitPaymentMethodModel(type: .achDirectDebit, name: "test_name")
        let config = ACHDirectDebitConfiguration().billingAddressCountryCodes(["US", "GB"])
        let sut = ACHDirectDebitComponent(
            paymentMethod: method,
            context: context,
            configuration: config
        )
        
        setupRootViewController(sut.viewController)
        wait(for: .milliseconds(300))
        
        XCTAssertNil(sut.viewController.view.findView(with: "AdyenComponents.ACHDirectDebitComponent.Test name"))
        XCTAssertEqual(sut.viewController.title, method.name.uppercased())
    }
    
    func test_stopLoading_shouldHidePayButtonActivityIndicator() {
        let paymentMethod = ACHDirectDebitPaymentMethodModel(type: .achDirectDebit, name: "Test name")
        let config = ACHDirectDebitConfiguration().billingAddressCountryCodes(["US", "GB"])
        let sut = ACHDirectDebitComponent(
            paymentMethod: paymentMethod,
            context: context,
            configuration: config
        )

        setupRootViewController(sut.viewController)
        wait(for: .milliseconds(300))
        
        XCTAssertFalse(sut.payButton.showsActivityIndicator)
        sut.payButton.showsActivityIndicator = true
        sut.stopLoading()
        XCTAssertFalse(sut.payButton.showsActivityIndicator)
    }

    func test_submit_withEmptyFields_shouldShowValidationErrors() {
        let paymentMethod = ACHDirectDebitPaymentMethodModel(type: .achDirectDebit, name: "Test name")
        let sut = ACHDirectDebitComponent(
            paymentMethod: paymentMethod,
            context: context
        )

        setupRootViewController(sut.viewController)
        wait(for: .milliseconds(300))
        
        let payButtonItemViewButton: UIControl? = sut.viewController.view.findView(with: "AdyenComponents.ACHDirectDebitComponent.payButtonItem.button")
        let nameItemView: FormTextItemView<FormTextInputItem>? = sut.viewController.view.findView(with: "AdyenComponents.ACHDirectDebitComponent.holderNameItem")
        let accountNumberItemView: FormTextItemView<FormTextInputItem>? = sut.viewController.view.findView(with: "AdyenComponents.ACHDirectDebitComponent.bankAccountNumberItem")
        let routingNumberItemView: FormTextItemView<FormTextInputItem>? = sut.viewController.view.findView(with: "AdyenComponents.ACHDirectDebitComponent.bankRoutingNumberItem")

        payButtonItemViewButton?.sendActions(for: .touchUpInside)

        XCTAssertEqual(nameItemView?.footerLabel.text, "Invalid account holder name")
        XCTAssertEqual(accountNumberItemView?.footerLabel.text, "Invalid account number")
        XCTAssertEqual(routingNumberItemView?.footerLabel.text, "Invalid ABA routing number")
    }
    
    func test_storeDetailsItem_withZeroAmount_shouldShowAndSubmitShopperChoice() throws {
        let zeroAmountContext = AdyenContext(
            apiContext: Dummy.apiContext,
            amount: Amount(value: 0, currencyCode: "USD"),
            publicKey: Dummy.publicKey,
            browserInfo: nil,
            analyticsProvider: AnalyticsProviderMock()
        )
        let paymentMethod = ACHDirectDebitPaymentMethodModel(type: .achDirectDebit, name: "Test name")
        let configuration = ACHDirectDebitConfiguration()
            .showStorePaymentMethod(true)
            .showBillingAddress(false)
        let sut = ACHDirectDebitComponent(
            paymentMethod: paymentMethod,
            context: zeroAmountContext,
            configuration: configuration
        )
        let delegate = PaymentComponentDelegateMock()
        sut.delegate = delegate
        setupRootViewController(sut.viewController)

        let storeDetailsToggleView: UIView? = sut.viewController.view.findView(
            with: "AdyenComponents.ACHDirectDebitComponent.storeDetailsItem"
        )
        XCTAssertNotNil(storeDetailsToggleView)

        sut.holderNameItem.value = "Test Shopper"
        sut.bankAccountNumberItem.value = "123456789"
        sut.bankRoutingNumberItem.value = "121000358"
        sut.performSubmit()

        let data = try XCTUnwrap(delegate.didSubmitReceivedArguments?.data)
        XCTAssertEqual(data.storePaymentMethod, false)
    }

    func test_submit_withValidInput_shouldProvideACHDirectDebitDetails() throws {
        let paymentMethod = ACHDirectDebitPaymentMethodModel(type: .achDirectDebit, name: "Test name")
        let sut = ACHDirectDebitComponent(
            paymentMethod: paymentMethod,
            context: context,
            configuration: ACHDirectDebitConfiguration().shopperInformation(shopperInformation).showBillingAddress(false)
        )

        setupRootViewController(sut.viewController)

        let delegateMock = PaymentComponentDelegateMock()
        sut.delegate = delegateMock
        
        let payButtonItemViewButton: FormButtonItemView = try XCTUnwrap(sut.viewController.view.findView(with: "AdyenComponents.ACHDirectDebitComponent.payButtonItem"))
        let nameItemView: FormTextItemView<FormTextInputItem> = try XCTUnwrap(sut.viewController.view.findView(with: "AdyenComponents.ACHDirectDebitComponent.holderNameItem"))
        let accountNumberItemView: FormTextItemView<FormTextInputItem> = try XCTUnwrap(sut.viewController.view.findView(with: "AdyenComponents.ACHDirectDebitComponent.bankAccountNumberItem"))
        let routingNumberItemView: FormTextItemView<FormTextInputItem> = try XCTUnwrap(sut.viewController.view.findView(with: "AdyenComponents.ACHDirectDebitComponent.bankRoutingNumberItem"))

        self.populate(textItemView: nameItemView, with: "test")
        self.populate(textItemView: accountNumberItemView, with: "123456789")
        self.populate(textItemView: routingNumberItemView, with: "121000358")

        wait(until: routingNumberItemView, at: \.textField.text, is: "121000358")
        
        payButtonItemViewButton.didTapButton()
        wait(until: payButtonItemViewButton, at: \.item.showsActivityIndicator, is: true)

        let arguments = try XCTUnwrap(delegateMock.didSubmitReceivedArguments)
        XCTAssertTrue(arguments.component === sut)
        XCTAssertTrue(arguments.data.paymentMethod is ACHDirectDebitDetails)
        let data = try XCTUnwrap(arguments.data.paymentMethod as? ACHDirectDebitDetails)
        XCTAssertEqual(data.holderName, "test")
        XCTAssertNotNil(data.encryptedBankAccountNumber)
        XCTAssertNotNil(data.encryptedBankRoutingNumber)
        XCTAssertNotNil(data.billingAddress)
    }

    func test_viewDidLoad_shouldSendInitialAndRenderedEvents() {
        
        // Given
        let analyticsProviderMock = AnalyticsProviderMock()
        let context = AdyenContext(
            apiContext: Dummy.apiContext,
            amount: Dummy.amount,
            publicKey: Dummy.publicKey,
            browserInfo: nil,
            analyticsProvider: analyticsProviderMock
        )
        let paymentMethod = ACHDirectDebitPaymentMethodModel(type: .achDirectDebit, name: "Test name")
        let sut = ACHDirectDebitComponent(
            paymentMethod: paymentMethod,
            context: context,
            configuration: ACHDirectDebitConfiguration().showBillingAddress(false)
        )

        // When
        sut.viewDidLoad(viewController: sut.viewController)

        // Then
        XCTAssertEqual(analyticsProviderMock.initialEventCallsCount, 1)
        XCTAssertEqual(analyticsProviderMock.infos.count, 1)
        let infoType = analyticsProviderMock.infos.first?.type
        XCTAssertEqual(infoType, .rendered)
    }

    func test_performSubmit_shouldCallDelegateDidSubmit() throws {
        // Given
        let paymentMethod = ACHDirectDebitPaymentMethodModel(type: .achDirectDebit, name: "Test name")
        let configuration = ACHDirectDebitConfiguration().showBillingAddress(false)
        let sut = ACHDirectDebitComponent(
            paymentMethod: paymentMethod,
            context: context,
            configuration: configuration
        )

        setupRootViewController(sut.viewController)

        let paymentDelegateMock = PaymentComponentDelegateMock()
        sut.delegate = paymentDelegateMock

        let nameItemView: FormTextItemView<FormTextInputItem> = try XCTUnwrap(sut.viewController.view.findView(with: "AdyenComponents.ACHDirectDebitComponent.holderNameItem"))
        let accountNumberItemView: FormTextItemView<FormTextInputItem> = try XCTUnwrap(sut.viewController.view.findView(with: "AdyenComponents.ACHDirectDebitComponent.bankAccountNumberItem"))
        let routingNumberItemView: FormTextItemView<FormTextInputItem> = try XCTUnwrap(sut.viewController.view.findView(with: "AdyenComponents.ACHDirectDebitComponent.bankRoutingNumberItem"))

        self.populate(textItemView: nameItemView, with: "test")
        self.populate(textItemView: accountNumberItemView, with: "123456789")
        self.populate(textItemView: routingNumberItemView, with: "121000358")

        // When
        sut.performSubmit()

        // Then
        let component = try XCTUnwrap(paymentDelegateMock.didSubmitReceivedArguments?.component)
        XCTAssertTrue(component === sut)
        XCTAssertEqual(paymentDelegateMock.didSubmitCallsCount, 1)
    }
}
