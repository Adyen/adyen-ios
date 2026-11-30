//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenCard
@testable import AdyenDropIn
@testable import AdyenEncryption
@_spi(AdyenInternal) @testable import AdyenUI
import XCTest

@MainActor
class CardComponentTests: XCTestCase {

    var context: AdyenContext {
        Dummy.context
    }

    var method: CardPaymentMethod {
        .init(
            type: .bcmc,
            name: "Test name",
            fundingSource: .credit,
            brands: [.visa, .americanExpress, .masterCard]
        )
    }
    
    var storedMethod: StoredCardPaymentMethod {
        .init(
            type: .scheme,
            name: "Test name",
            identifier: "id",
            fundingSource: .credit,
            supportedShopperInteractions: [.shopperPresent],
            brand: .visa,
            lastFour: "1234",
            expiryMonth: "12",
            expiryYear: "22",
            holderName: "holderName"
        )
    }
    
    override func setUp() async throws {
        try await super.setUp()
        AdyenDependencyValues.overrideTestValues {
            $0.imageLoader = ImageLoaderMock()
        }
    }
    
    override func tearDown() async throws {
        AdyenDependencyValues.resetTestValues()
        try await super.tearDown()
    }
    
    func test_supportedCardBrands_whenPaymentMethodBrandsIncludeUSDebitBrands_shouldIncludeUSDebitBrands() {
        let brands: [CardBrand] = [.visa, .masterCard, .accel, .pulse, .star, .nyce]
        let paymentMethod = CardPaymentMethod(
            type: .bcmc,
            name: "Test name",
            fundingSource: .credit,
            brands: brands
        )

        let sut = CardComponent(
            paymentMethod: paymentMethod,
            context: context,
            configuration: CardConfiguration()
        )

        XCTAssertEqual(sut.supportedCardBrands, brands)
    }

    func test_supportedCardBrands_whenConfiguredBrandsIncludeUSDebitBrands_shouldIncludeUSDebitBrands() {
        let brands: [CardBrand] = [.visa, .masterCard, .accel, .pulse, .star, .nyce]
        var configuration = CardConfiguration()
        configuration.supportedCardBrands = brands

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )

        XCTAssertEqual(sut.supportedCardBrands, brands)
    }

    func test_cardBrandLogos_whenSupportedBrandsIncludeUSDebitBrands_shouldExcludeUSDebitLogos() {
        let visibleBrands: [CardBrand] = [.visa, .masterCard]
        var configuration = CardConfiguration()
        configuration.supportedCardBrands = visibleBrands + [.accel, .pulse, .star, .nyce]

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )

        let numberContainerItem = sut.cardViewController.items.numberContainerItem
        XCTAssertEqual(numberContainerItem.cardBrandLogos.map(\.brand), visibleBrands)
        XCTAssertEqual(numberContainerItem.numberItem.cardBrandLogos.map(\.brand), visibleBrands)
    }

    func test_binLookup_whenSupportedBrandsIncludeUSDebitBrands_shouldSendUSDebitBrandsAsSupported() {
        let brands: [CardBrand] = [.visa, .masterCard, .accel, .pulse, .star, .nyce]
        var configuration = CardConfiguration()
        configuration.supportedCardBrands = brands
        let binInfoProviderMock = BinInfoProviderMock()
        let fetchExpectation = expectation(description: "Bin lookup requested")
        binInfoProviderMock.onFetch = { _ in fetchExpectation.fulfill() }

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration,
            binProvider: binInfoProviderMock
        )
        sut.didChange(pan: "41111111111")

        wait(for: [fetchExpectation], timeout: 2)
        XCTAssertEqual(binInfoProviderMock.receivedSupportedTypes, brands)
    }

    func test_didChange_whenPanShorterThanBinLookupThreshold_shouldRequestBrandImmediately() {
        let binInfoProviderMock = BinInfoProviderMock()
        var fetchCount = 0
        binInfoProviderMock.onFetch = { _ in fetchCount += 1 }
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration(),
            binProvider: binInfoProviderMock
        )

        sut.didChange(pan: "4")
        sut.didChange(pan: "41")
        sut.didChange(pan: "411")

        XCTAssertEqual(fetchCount, 3)
    }

    func test_selectedBrand_whenBinLookupReturnsVisaAndStar_shouldBeNil() {
        var configuration = CardConfiguration()
        configuration.supportedCardBrands = [.visa, .masterCard, .star]

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )
        sut.viewController.loadViewIfNeeded()

        let response = BinLookupResponse(
            brands: [DetectedCardBrand(brand: .visa), DetectedCardBrand(brand: .star)],
            issuingCountryCode: "US",
            isCreatedLocally: false
        )
        sut.cardViewController.handleBinLookupResponse(response)

        XCTAssertEqual(sut.cardViewController.items.numberContainerItem.numberItem.brandDisplayMode, .dualUnselectable)
        XCTAssertNil(sut.cardViewController.selectedBrand)
    }

    func test_selectedBrand_whenBinLookupReturnsSingleBrand_shouldBeDetectedBrand() {
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration()
        )
        sut.viewController.loadViewIfNeeded()

        let response = BinLookupResponse(
            brands: [DetectedCardBrand(brand: .visa)],
            issuingCountryCode: "US",
            isCreatedLocally: false
        )
        sut.cardViewController.handleBinLookupResponse(response)

        XCTAssertEqual(sut.cardViewController.selectedBrand, CardBrand.visa.rawValue)
    }

    func test_cardViewController_shouldRequireKeyboardInput() throws {
        // Given
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration()
        )
        
        // When
        sut.viewController.loadViewIfNeeded()

        // Then
        let securedViewController = try XCTUnwrap(sut.viewController as? SecuredViewController<CardViewController>)
        let cardViewController = securedViewController.childViewController
        XCTAssertTrue(cardViewController.requiresKeyboardInput)
    }

    func test_requiresUserInteraction_shouldBeTrue() {
        // Given
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration()
        )

        // Then
        XCTAssertTrue(sut.requiresUserInteraction)
    }

    func test_formItems_withCustomTableName_shouldUseLocalizedStrings() {

        var configuration = CardConfiguration()
        configuration.showCardholderName = true
        configuration.localizationParameters = LocalizationParameters(tableName: "AdyenUIHost", keySeparator: nil)
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )
        let items = sut.cardViewController.items

        XCTAssertEqual(items.expiryDateItem.title, localizedString(.cardExpiryItemTitle, nil))
        XCTAssertEqual(items.expiryDateItem.placeholder, localizedString(.cardExpiryDateHint, sut.configuration.localizationParameters))
        XCTAssertEqual(items.expiryDateItem.validationFailureMessage, localizedString(.cardExpiryItemInvalid, sut.configuration.localizationParameters))

        XCTAssertEqual(items.securityCodeItem.title, localizedString(.cardSecurityCodeLabel, sut.configuration.localizationParameters))
        XCTAssertEqual(items.securityCodeItem.placeholder, localizedString(.cardSecurityCodeHintThreeDigits, sut.configuration.localizationParameters))
        XCTAssertEqual(items.securityCodeItem.validationFailureMessage, localizedString(.cardSecurityCodeErrorEmptyThreeDigits, sut.configuration.localizationParameters))

        XCTAssertEqual(items.holderNameItem.title, localizedString(.cardNameItemTitle, sut.configuration.localizationParameters))
        XCTAssertEqual(items.holderNameItem.placeholder, localizedString(.cardNameItemPlaceholder, sut.configuration.localizationParameters))
        XCTAssertEqual(items.holderNameItem.validationFailureMessage, localizedString(.cardNameItemInvalid, sut.configuration.localizationParameters))

        XCTAssertEqual(items.storeDetailsItem.title, localizedString(.cardStoreDetailsLabel, sut.configuration.localizationParameters))

        XCTAssertEqual(items.button.title, AmountAwarePaymentStringsPolicy.payButtonTitle(with: context.amount, localizationParameters: sut.configuration.localizationParameters))
    }

    func test_formItems_withCustomKeySeparator_shouldUseLocalizedStrings() {
        
        var configuration = CardConfiguration()
        configuration.showCardholderName = true
        configuration.localizationParameters = LocalizationParameters(tableName: "AdyenUIHostCustomSeparator", keySeparator: "_")
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )

        let items = sut.cardViewController.items
        XCTAssertEqual(items.expiryDateItem.title, localizedString(.cardExpiryItemTitle, nil))
        XCTAssertEqual(items.expiryDateItem.placeholder, localizedString(LocalizationKey(key: "adyen_checkout_card_expiry_date_hint"), sut.configuration.localizationParameters))
        XCTAssertEqual(items.expiryDateItem.validationFailureMessage, localizedString(LocalizationKey(key: "adyen_card_expiryItem_invalid"), sut.configuration.localizationParameters))

        XCTAssertEqual(items.securityCodeItem.title, localizedString(LocalizationKey(key: "adyen_checkout_card_security_code_label"), sut.configuration.localizationParameters))
        XCTAssertEqual(items.securityCodeItem.placeholder, localizedString(LocalizationKey(key: "adyen_checkout_card_security_code_hint_three_digits"), sut.configuration.localizationParameters))
        XCTAssertEqual(items.securityCodeItem.validationFailureMessage, localizedString(LocalizationKey(key: "adyen_checkout_card_security_code_error_empty_three_digits"), sut.configuration.localizationParameters))

        XCTAssertEqual(items.holderNameItem.title, localizedString(LocalizationKey(key: "adyen_card_nameItem_title"), sut.configuration.localizationParameters))
        XCTAssertEqual(items.holderNameItem.placeholder, localizedString(LocalizationKey(key: "adyen_card_nameItem_placeholder"), sut.configuration.localizationParameters))
        XCTAssertEqual(items.holderNameItem.validationFailureMessage, localizedString(LocalizationKey(key: "adyen_card_nameItem_invalid"), sut.configuration.localizationParameters))

        XCTAssertEqual(items.storeDetailsItem.title, localizedString(LocalizationKey(key: "adyen_checkout_card_store_details_label"), sut.configuration.localizationParameters))

        XCTAssertEqual(items.button.title, AmountAwarePaymentStringsPolicy.payButtonTitle(with: context.amount, localizationParameters: sut.configuration.localizationParameters))
    }

    func test_cardComponent_withLegacyLocalizationParameters_shouldRenderLocalizedTitles() {
        var configuration = CardConfiguration()
        configuration.showCardholderName = true
        configuration.localizationParameters = LocalizationParameters(tableName: "AdyenUIHost", keySeparator: nil)

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )
        let items = sut.cardViewController.items

        XCTAssertEqual(items.expiryDateItem.placeholder, localizedString(.cardExpiryDateHint, configuration.localizationParameters))
        XCTAssertEqual(items.securityCodeItem.title, localizedString(.cardSecurityCodeLabel, configuration.localizationParameters))
        XCTAssertEqual(items.holderNameItem.title, localizedString(.cardNameItemTitle, configuration.localizationParameters))
    }

    func test_cardComponent_withLegacyLocalizationParameters_shouldRenderLocalizedSubmitButton() {
        var configuration = CardConfiguration()
        configuration.localizationParameters = LocalizationParameters(tableName: "AdyenUIHost", keySeparator: nil)

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )

        XCTAssertEqual(sut.cardViewController.items.button.title, "Test-Pay €1.00")
    }

    func test_component_withCustomTheme_shouldApplyThemeStyles() {
        // Given - custom theme with distinctive colors and button styling
        let textColor = UIColor.systemTeal
        let customColors = CheckoutColors(
            container: .yellow,
            containerOutline: .purple,
            primary: .blue,
            highlight: .blue,
            text: textColor
        )
        
        var configuration = CardConfiguration()
        configuration.showCardholderName = true
        configuration.showStorePaymentMethod = true
        configuration.theme = CheckoutTheme(colors: customColors)
            .primaryButton(backgroundColor: .red, textColor: .white, cornerRadius: 12)
            .cornerRadius(8)

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )

        setupRootViewController(sut.viewController)
        wait(for: .milliseconds(300))

        // MARK: - Test 1: Semantic Text Color Applied to All Text Fields
        
        // Card number field
        let cardNumberItemTitleLabel: UILabel? = sut.viewController.view.findView(with: "AdyenCard.FormCardNumberContainerItem.numberItem.titleLabel")
        let cardNumberItemTextField: UITextField? = sut.viewController.view.findView(with: "AdyenCard.FormCardNumberContainerItem.numberItem.textField")
        let cardNumberItemContainer: UIView? = sut.viewController.view.findView(with: "AdyenCard.FormCardNumberContainerItem.numberItem")
        
        XCTAssertEqual(cardNumberItemTitleLabel?.textColor, textColor, "Card number title should use theme text color")
        XCTAssertEqual(cardNumberItemTextField?.textColor, textColor, "Card number text should use theme text color")
        
        // Holder name field
        let holderNameItemTitleLabel: UILabel? = sut.viewController.view.findView(with: "AdyenCard.CardComponent.holderNameItem.titleLabel")
        let holderNameItemTextField: UITextField? = sut.viewController.view.findView(with: "AdyenCard.CardComponent.holderNameItem.textField")
        let holderNameItemContainer: UIView? = sut.viewController.view.findView(with: "AdyenCard.CardComponent.holderNameItem")
        
        XCTAssertEqual(holderNameItemTitleLabel?.textColor, textColor, "Holder name title should use theme text color")
        XCTAssertEqual(holderNameItemTextField?.textColor, textColor, "Holder name text should use theme text color")
        
        // Expiry date field
        let expiryDateItemTitleLabel: UILabel? = sut.viewController.view.findView(with: "AdyenCard.CardComponent.expiryDateItem.titleLabel")
        let expiryDateItemTextField: UITextField? = sut.viewController.view.findView(with: "AdyenCard.CardComponent.expiryDateItem.textField")
        let expiryDateItemContainer: UIView? = sut.viewController.view.findView(with: "AdyenCard.CardComponent.expiryDateItem")
        
        XCTAssertEqual(expiryDateItemTitleLabel?.textColor, textColor, "Expiry date title should use theme text color")
        XCTAssertEqual(expiryDateItemTextField?.textColor, textColor, "Expiry date text should use theme text color")
        
        // Security code field
        let securityCodeItemTitleLabel: UILabel? = sut.viewController.view.findView(with: "AdyenCard.CardComponent.securityCodeItem.titleLabel")
        let securityCodeItemTextField: UITextField? = sut.viewController.view.findView(with: "AdyenCard.CardComponent.securityCodeItem.textField")
        let securityCodeItemContainer: UIView? = sut.viewController.view.findView(with: "AdyenCard.CardComponent.securityCodeItem")
        let securityCodeCvvHint: UIView? = sut.viewController.view.findView(with: "AdyenCard.CardComponent.securityCodeItem.cvvHintIcon")
        
        XCTAssertEqual(securityCodeItemTitleLabel?.textColor, textColor, "Security code title should use theme text color")
        XCTAssertEqual(securityCodeItemTextField?.textColor, textColor, "Security code text should use theme text color")
        XCTAssertNotNil(securityCodeCvvHint, "CVV hint should be present")
        
        // MARK: - Test 2: Containers Exist and Are Styled
        
        // Verify containers exist (background colors will be implemented in later migration phases)
        XCTAssertNotNil(cardNumberItemContainer, "Card number container should exist")
        XCTAssertNotNil(holderNameItemContainer, "Holder name container should exist")
        XCTAssertNotNil(expiryDateItemContainer, "Expiry date container should exist")
        XCTAssertNotNil(securityCodeItemContainer, "Security code container should exist")
        
        // MARK: - Test 3: Pay Button Uses Theme
        
        let payButton: UIControl? = sut.viewController.view.findView(with: "AdyenCard.CardComponent.payButtonItem.button")
        let payButtonTitle: UILabel? = sut.viewController.view.findView(with: "AdyenCard.CardComponent.payButtonItem.button.titleLabel")
        
        XCTAssertNotNil(payButton, "Pay button should exist")
        XCTAssertEqual(payButton?.backgroundColor, .red, "Pay button should use theme button background color")
        XCTAssertEqual(payButtonTitle?.textColor, .white, "Pay button title should use theme button text color")
        
        // Verify button corner radius
        if let payButton {
            XCTAssertEqual(payButton.layer.cornerRadius, 12, accuracy: 0.1, "Pay button should use theme corner radius")
        }
        
        // MARK: - Test 4: Store Details Toggle Present
        
        let storeDetailsToggle: UISwitch? = sut.viewController.view.findView(with: "AdyenCard.CardComponent.storeDetailsItem.switch")
        XCTAssertNotNil(storeDetailsToggle, "Store details toggle should be present when configured")
    }

    func test_cardViewController_whenInterfaceStyleChanges_shouldRefreshHolderNameBorderColor() throws {
        // Given
        let expectedBorderColor = dynamicColor(light: .systemGreen, dark: .systemBlue)
        let expectedActiveBorderColor = dynamicColor(light: .orange, dark: .purple)

        var configuration = CardConfiguration()
        configuration.showCardholderName = true
        configuration.theme = CheckoutTheme(
            colors: CheckoutColors(
                containerOutline: expectedBorderColor,
                primary: expectedActiveBorderColor
            )
        )

        let sut = makeSUT(configuration: configuration)

        setupRootViewController(sut.cardViewController)

        let holderNameItemView: FormTextInputItemView = try XCTUnwrap(
            sut.cardViewController.view.findView(with: CardViewIdentifier.holdername)
        )
        let holderNameContainer: UIView = try XCTUnwrap(
            sut.cardViewController.view.findView(with: "\(CardViewIdentifier.holdername).entryTextStackView")
        )

        // When / Then
        setInterfaceStyle(.light)
        XCTAssertEqual(holderNameContainer.layer.borderColor, resolvedBorderColor(for: expectedBorderColor, interfaceStyle: .light))

        triggerEditing(on: holderNameItemView, isEditing: true)
        XCTAssertEqual(holderNameContainer.layer.borderColor, resolvedBorderColor(for: expectedActiveBorderColor, interfaceStyle: .light))

        setInterfaceStyle(.dark)
        XCTAssertEqual(holderNameContainer.layer.borderColor, resolvedBorderColor(for: expectedActiveBorderColor, interfaceStyle: .dark))

        triggerEditing(on: holderNameItemView, isEditing: false)
        XCTAssertEqual(holderNameContainer.layer.borderColor, resolvedBorderColor(for: expectedBorderColor, interfaceStyle: .dark))
    }

    func test_cardViewController_whenInterfaceStyleChanges_shouldRefreshBillingAddressBorderColor() throws {
        // Given
        let expectedBorderColor = dynamicColor(light: .systemGreen, dark: .systemBlue)

        var configuration = CardConfiguration()
        configuration.billingAddressMode = .lookup()
        configuration.theme = CheckoutTheme(
            colors: CheckoutColors(
                containerOutline: expectedBorderColor
            )
        )

        let sut = makeSUT(
            configuration: configuration,
            addressCallbacks: AddressCallbacks(onAddressLookup: { _ in [] })
        )

        setupRootViewController(sut.cardViewController)

        let billingAddressView: FormAddressPickerItemView = try XCTUnwrap(
            sut.cardViewController.view.findView(by: CardViewIdentifier.billingAddress)
        )

        // When / Then
        setInterfaceStyle(.light)
        XCTAssertEqual(billingAddressView.containerView.layer.borderColor, resolvedBorderColor(for: expectedBorderColor, interfaceStyle: .light))

        setInterfaceStyle(.dark)
        XCTAssertEqual(billingAddressView.containerView.layer.borderColor, resolvedBorderColor(for: expectedBorderColor, interfaceStyle: .dark))
    }

    func test_viewController_shouldNotShowBigTitle() {

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration()
        )
        
        setupRootViewController(sut.viewController)
        
        XCTAssertNil(sut.viewController.view.findView(with: "AdyenCard.CardComponent.Test name"))
        XCTAssertEqual(sut.viewController.title, method.name)
    }

    func test_securityCodeField_whenConfiguredToHide_shouldNotBeVisible() {
        var configuration = CardConfiguration()
        configuration.showSecurityCode = false
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )

        setupRootViewController(sut.viewController)
        
        let securityCodeView: FormCardSecurityCodeItemView? = sut.viewController.view.findView(with: "AdyenCard.CardComponent.securityCodeItem")

        XCTAssertNil(securityCodeView)
    }

    func test_securityCodeField_shouldBeVisibleByDefault() {

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration()
        )
        
        setupRootViewController(sut.viewController)
        
        let securityCodeView: FormCardSecurityCodeItemView? = sut.viewController.view.findView(with: "AdyenCard.CardComponent.securityCodeItem")

        XCTAssertNotNil(securityCodeView)
    }

    func test_securityCodeHint_whenCardNumberChanges_shouldUpdateHint() throws {

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration()
        )
        
        setupRootViewController(sut.viewController)
        
        let cardNumberItemView: FormTextItemView<FormCardNumberItem>? = sut.viewController.view.findView(with: "AdyenCard.FormCardNumberContainerItem.numberItem")
        let securityCodeCvvHint: FormCardSecurityCodeItemView.HintView? = sut.viewController.view.findView(with: "AdyenCard.CardComponent.securityCodeItem.cvvHintIcon")
        let securityCodeItemView: FormTextItemView<FormCardSecurityCodeItem>? = sut.viewController.view.findView(with: "AdyenCard.CardComponent.securityCodeItem")

        XCTAssertNotNil(securityCodeCvvHint)
        XCTAssertFalse(try XCTUnwrap(securityCodeCvvHint?.showFront))
        XCTAssertEqual(securityCodeItemView?.footerLabel.text, "3 digits on back of card")

        try self.populate(textItemView: XCTUnwrap(cardNumberItemView), with: "370000")
        XCTAssertTrue(try XCTUnwrap(securityCodeCvvHint?.showFront))
        XCTAssertEqual(securityCodeItemView?.footerLabel.text, "4 digits on front of card")

    }

    func test_onBinChangeAndOnBinLookup_whenCardNumberEntered_shouldBeCalledWithCorrectValues() {
        let cardBrandProviderMock = BinInfoProviderMock()
        cardBrandProviderMock.onFetch = {
            $0(BinLookupResponse(brands: [DetectedCardBrand(brand: .americanExpress)], isCreatedLocally: false))
        }

        let expectationBin = XCTestExpectation(description: "Bin Expectation")
        let expectationCardBrand = XCTestExpectation(description: "CardBrand Expectation")
        
        let callbacks = CardCallbacks()
            .onBinChange { value in
                XCTAssertEqual(value, "371449")
                expectationBin.fulfill()
            }
            .onBinLookup { value in
                let expected = BinLookupData(
                    issuingCountryCode: "NL",
                    brands: [BinLookupBrand(brand: "amex", supported: true, paymentMethodVariant: nil)]
                )
                XCTAssertEqual(value, expected)
                expectationCardBrand.fulfill()
            }

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration(),
            binProvider: cardBrandProviderMock,
            callbacks: callbacks
        )

        setupRootViewController(sut.viewController)
        
        self.fillCard(on: sut.viewController.view, with: Dummy.amexCard)
        self.tapSubmitButton(on: sut.viewController.view)

        wait(for: [expectationBin, expectationCardBrand], timeout: 10)
    }
    
    func test_securityCodeAccessory_givenValidThreeDigitCode_whenAmexNumberEntered_shouldShowHint() throws {
        let sut = CardComponent(paymentMethod: method, context: context, configuration: CardConfiguration())
        setupRootViewController(sut.viewController)
        let securityCodeItemView: FormCardSecurityCodeItemView? = sut.viewController.view.findView(
            with: "AdyenCard.CardComponent.securityCodeItem"
        )
        let cardNumberItemView: FormTextItemView<FormCardNumberItem>? = sut.viewController.view.findView(
            with: "AdyenCard.FormCardNumberContainerItem.numberItem"
        )

        try populate(textItemView: XCTUnwrap(securityCodeItemView), with: "123")
        XCTAssertEqual(securityCodeItemView?.accessory, .valid, "Precondition: checkmark should be shown for a valid code")

        try populate(textItemView: XCTUnwrap(cardNumberItemView), with: "371449")

        let securityCodeView = try XCTUnwrap(securityCodeItemView)
        XCTAssertFalse(securityCodeView.isValid)
        XCTAssertEqual(securityCodeView.accessory, .customView(securityCodeView.cardHintView))
    }

    func test_securityCodeFormatter_whenCardBrandChanges_shouldUpdateMaxLength() throws {
        
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration()
        )
        
        setupRootViewController(sut.viewController)
        
        let securityCodeItemView: FormTextItemView<FormCardSecurityCodeItem>? = sut.viewController.view.findView(with: "AdyenCard.CardComponent.securityCodeItem")
        let cardNumberItemView: FormTextItemView<FormCardNumberItem>? = sut.viewController.view.findView(with: "AdyenCard.FormCardNumberContainerItem.numberItem")
        let securityCodeCvvHint: FormCardSecurityCodeItemView.HintView? = sut.viewController.view.findView(with: "AdyenCard.CardComponent.securityCodeItem.cvvHintIcon")

        XCTAssertNotNil(securityCodeCvvHint)
        try self.populate(textItemView: XCTUnwrap(securityCodeItemView), with: "12345")
        XCTAssertEqual(securityCodeItemView?.textField.text, "123")

        try self.populate(textItemView: XCTUnwrap(cardNumberItemView), with: "370000")
        try self.populate(textItemView: XCTUnwrap(securityCodeItemView), with: "12345")
        XCTAssertEqual(securityCodeItemView?.textField.text, "1234")

    }

    func test_formFields_withCustomTintColor_shouldApplyTintColor() throws {
        guard #available(iOS 17.0, *) else {
            throw XCTSkip("This test is flaky on macos-12 runners that are needed to test on older iOS versions - so we skip it")
        }
        guard #available(iOS 26.0, *) else {
            throw XCTSkip("This test is flaky on iOS 26 beta so far - so we skip it")
        }

        var configuration = CardConfiguration()

        let tintColor = UIColor.black
        let textColor = UIColor.systemTeal
        
        configuration.theme = CheckoutTheme(colors: CheckoutColors(primary: tintColor, text: textColor))

        let component = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )

        presentOnRoot(component.viewController)

        let switchView: UISwitch = try XCTUnwrap(component.viewController.view.findView(with: "AdyenCard.CardComponent.storeDetailsItem.switch"))
        switchView.isOn = true
        let securityCodeItemView: FormTextItemView<FormCardSecurityCodeItem> = try XCTUnwrap(component.viewController.view.findView(with: "AdyenCard.CardComponent.securityCodeItem"))

        XCTAssertEqual(switchView.onTintColor?.cgColor, tintColor.cgColor)
        XCTAssertEqual(securityCodeItemView.titleLabel.textColor?.cgColor, textColor.cgColor)

        try withoutAnimation {
            focus(textItemView: securityCodeItemView)
        }

        XCTAssertEqual(securityCodeItemView.titleLabel.textColor?.cgColor, textColor.cgColor)
    }

    // TODO: Fix Later
//    func testSuccessTintColorCustomization() throws {
//        // Given
//        var style = FormComponentStyle(tintColor: .systemYellow)
//        style.textField.title.color = .gray
//        var configuration = CardComponentConfiguration()
//        configuration.style = style
//        let sut = CardComponent(
//            paymentMethod: method,
//            context: context,
//            configuration: configuration
//        )
//
//        // When
//        setupRootViewController(sut.viewController)
//
//        // Then
//        let view: UIView = sut.viewController.view
//
//        let securityCodeItemView: FormCardSecurityCodeItemView = try XCTUnwrap(view.findView(with: "AdyenCard.CardComponent.securityCodeItem"))
//
//       XCTAssertEqual(securityCodeItemView.titleLabel.textColor, .gray)
//
//        populate(textItemView: securityCodeItemView, with: "123")
//
//        wait(until: securityCodeItemView, at: \.cardHintView.tintColor, is: .systemYellow)
//    }

    // TODO: FIX ME
//    func testStoredCardPaymentLocalizationWithNoCVV() throws {
//        var configuration = CardComponentConfiguration()
//        configuration.showSecurityCodeForStoredCard = false
//        configuration.localizationParameters = LocalizationParameters(tableName: "AdyenUIHostCustomSeparator", keySeparator: "_")
//        let sut = CardComponent(
//            paymentMethod: storedMethod,
//            context: context,
//            configuration: configuration
//        )
//
//        XCTAssertNotNil(sut.storedCardComponent)
//        XCTAssertNotNil(sut.storedCardComponent as? StoredPaymentMethodComponent)
//        XCTAssertTrue(sut.storedCardComponent?.viewController is UIAlertController)
//        let vc = sut.viewController as? UIAlertController
//        XCTAssertEqual(vc?.message, "•••• 1234")
//        XCTAssertEqual(vc?.title, "Test-Confirm Test name payment")
//        XCTAssertEqual(vc?.actions[0].title, "Test-Cancel")
//        XCTAssertEqual(vc?.actions[1].title, "Test-Pay €1.00")
//    }

//    func testStoredCardPaymentWithNoCVV() throws {
//        var configuration = CardComponentConfiguration()
//        configuration.showSecurityCodeForStoredCard = false
//        let sut = CardComponent(
//            paymentMethod: storedMethod,
//            context: context,
//            configuration: configuration
//        )
//
//        XCTAssertNotNil(sut.storedCardComponent)
//        XCTAssertNotNil(sut.storedCardComponent as? StoredPaymentMethodComponent)
//        XCTAssertTrue(sut.storedCardComponent?.viewController is UIAlertController)
//        let vc = sut.viewController as? UIAlertController
//        XCTAssertEqual(vc?.message, "•••• 1234")
//        XCTAssertEqual(vc?.title, "Confirm Test name payment")
//        XCTAssertEqual(vc?.actions[0].title, "Cancel")
//        XCTAssertEqual(vc?.actions[1].title, "Pay €1.00")
//    }

//    func testStoredCardPaymentWithNoCVVAndNoPayment() {
//        var configuration = CardComponentConfiguration()
//        configuration.showSecurityCodeForStoredCard = false
//        let context = Dummy.context(with: nil)
//        let sut = CardComponent(
//            paymentMethod: storedMethod,
//            context: context,
//            configuration: configuration
//        )
//        XCTAssertNotNil(sut.storedCardComponent)
//        XCTAssertNotNil(sut.storedCardComponent as? StoredPaymentMethodComponent)
//        XCTAssertTrue(sut.storedCardComponent?.viewController is UIAlertController)
//        let vc = sut.viewController as? UIAlertController
//        XCTAssertEqual(vc?.message, "•••• 1234")
//        XCTAssertEqual(vc?.title, "Confirm Test name payment")
//        XCTAssertEqual(vc?.actions[0].title, "Cancel")
//        XCTAssertEqual(vc?.actions[1].title, "Pay")
//    }
//
//    func testOneClickPayment() {
//        var configuration = CardComponentConfiguration()
//        configuration.showSecurityCodeForStoredCard = false
//        let sut = CardComponent(
//            paymentMethod: storedMethod,
//            context: context,
//            configuration: configuration
//        )
//        XCTAssertNotNil(sut.viewController as? UIAlertController)
//        XCTAssertNotNil(sut.storedCardComponent)
//        XCTAssertNotNil(sut.storedCardComponent as? StoredPaymentMethodComponent)
//    }

    func test_cardLogos_onInit_shouldShowUpTo4CardBrands() throws {
        // Given
        let method = CardPaymentMethod(type: .bcmc, name: "Test name", fundingSource: .credit, brands: [.visa, .americanExpress, .masterCard, .maestro, .jcb, .chinaUnionPay])
        let sut = CardComponent(
            paymentMethod: method,
            context: context
        )
        setupRootViewController(sut.viewController)

        let cardNumberItemView: FormCardNumberItemView? = sut.viewController.view.findView(with: "AdyenCard.FormCardNumberContainerItem.numberItem")
        XCTAssertNotNil(cardNumberItemView)
        let textItemView: FormTextItemView<FormCardNumberItem>? = try XCTUnwrap(cardNumberItemView?.findView(with: "AdyenCard.FormCardNumberContainerItem.numberItem"))
        XCTAssertNotNil(textItemView)
        let cardLogoView = try XCTUnwrap(cardNumberItemView?.detectedBrandsView)
        XCTAssertNotNil(cardLogoView)
        let cardNumberItem = try XCTUnwrap(cardNumberItemView?.item)
        
        XCTAssertEqual(cardNumberItem.cardBrandLogos.count, 6)
        XCTAssertFalse(cardLogoView.primaryLogoView.isHidden)
        XCTAssertTrue(cardLogoView.secondaryLogoView.isHidden)
    }

    func test_cardLogos_whenPANEntered_shouldUpdateVisibleLogos() throws {
        // Given

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration()
        )
        
        setupRootViewController(sut.viewController)

        let cardNumberItemView: FormCardNumberItemView = try XCTUnwrap(sut.viewController.view.findView(with: "AdyenCard.FormCardNumberContainerItem.numberItem"))
        let cardLogoView = cardNumberItemView.detectedBrandsView
        let cardNumberItem = cardNumberItemView.item
        
        self.populate(textItemView: cardNumberItemView, with: "3400")
        
        wait(until: cardNumberItem, at: \.cardBrandLogos.count, is: 3)
        wait(until: cardLogoView, at: \.primaryLogoView.isHidden, is: false)
        wait(until: cardLogoView, at: \.secondaryLogoView.isHidden, is: true)
    }

    func test_zeroAmount_whenRenderingPayButton_thenShowsSaveDetails() {
        let sut = makeSUT(
            configuration: CardConfiguration(),
            amount: Amount(value: 0, currencyCode: "EUR")
        )

        XCTAssertEqual(sut.cardViewController.items.button.title, "Save details")
    }

    func test_zeroAmount_whenConsentFieldIsConfiguredToShow_thenShowsFieldAndSubmitsShopperChoice() throws {
        // Zero-amount payments follow the configuration, like positive payments.
        try assertCardSubmission(
            amount: Amount(value: 0, currencyCode: "EUR"),
            showsStorePaymentMethod: true,
            expectsConsentField: true,
            expectedStorePaymentMethod: false
        )
    }

    func test_zeroAmount_whenConsentFieldIsConfiguredToHide_thenKeepsFieldHiddenAndSubmitsNoStorePaymentMethodValue() throws {
        // Hidden consent configuration omits storage choice, also for zero-amount payments.
        try assertCardSubmission(
            amount: Amount(value: 0, currencyCode: "EUR"),
            showsStorePaymentMethod: false,
            expectsConsentField: false,
            expectedStorePaymentMethod: nil
        )
    }

    func test_positiveAmount_whenConsentFieldIsVisibleAndNotSelected_thenSubmitsStorePaymentMethodFalse() throws {
        // Positive payments preserve shopper choice when consent is requested.
        try assertCardSubmission(
            amount: Amount(value: 1000, currencyCode: "EUR"),
            showsStorePaymentMethod: true,
            expectsConsentField: true,
            shopperSelectsStorePaymentMethod: false,
            expectedStorePaymentMethod: false
        )
    }

    func test_positiveAmount_whenConsentFieldIsVisibleAndSelected_thenSubmitsStorePaymentMethodTrue() throws {
        // Positive payments store credentials when shopper selects the consent field.
        try assertCardSubmission(
            amount: Amount(value: 1000, currencyCode: "EUR"),
            showsStorePaymentMethod: true,
            expectsConsentField: true,
            shopperSelectsStorePaymentMethod: true,
            expectedStorePaymentMethod: true
        )
    }

    func test_positiveAmount_whenConsentFieldIsConfiguredToHide_thenSubmitsNoStorePaymentMethodValue() throws {
        // Hidden consent configuration omits storage choice for positive payments.
        try assertCardSubmission(
            amount: Amount(value: 1000, currencyCode: "EUR"),
            showsStorePaymentMethod: false,
            expectsConsentField: false,
            expectedStorePaymentMethod: nil
        )
    }

    func test_submit_withValidData_shouldCallDelegateWithPaymentData() throws {
        // Given
        var configuration = CardConfiguration()
        configuration.billingAddressMode = .full(supportedCountryCodes: [], hideForCardBrands: [])
        let sut = CardComponent(
            paymentMethod: method,
            context: Dummy.context(with: nil),
            configuration: configuration,
            binProvider: BinInfoProviderMock()
        )

        let delegate = PaymentComponentDelegateMock()
        sut.delegate = delegate
        setupRootViewController(sut.viewController)

        let expectedVerificationAddress = PostalAddressMocks.newYorkPostalAddress

        let view: UIView = sut.viewController.view

        fillCard(on: view, with: Dummy.visaCard)

        let storeDetailsItemView: FormToggleItemView = try XCTUnwrap(view.findView(with: "AdyenCard.CardComponent.storeDetailsItem"))
        storeDetailsItemView.accessibilityActivate()

        let billingAddressView: FormAddressPickerItemView = try XCTUnwrap(view.findView(by: "AdyenCard.CardComponent.billingAddress"))
        billingAddressView.item.value = expectedVerificationAddress

        tapSubmitButton(on: view)

        XCTAssertEqual(delegate.didSubmitCallsCount, 1)
        let arguments = try XCTUnwrap(delegate.didSubmitReceivedArguments)
        let data = arguments.data
        XCTAssertTrue(arguments.component === sut)
        XCTAssertTrue(data.paymentMethod is CardDetails)
        let details = try XCTUnwrap(data.paymentMethod as? CardDetails)

        XCTAssertNotEqual(details.encryptedCardNumber, "4917 6100 0000 0000")
        XCTAssertNotEqual(details.encryptedExpiryYear, "30")
        XCTAssertNotEqual(details.encryptedExpiryMonth, "03")
        XCTAssertNotEqual(details.encryptedSecurityCode, "737")
        XCTAssertEqual(data.storePaymentMethod, true)
        XCTAssertEqual(data.billingAddress, expectedVerificationAddress)

        let finalizationExpectation = expectation(description: "Component should finalize.")
        Task {
            await sut.finalizeIfNeeded(success: true)
            XCTAssertEqual(sut.cardViewController.view.isUserInteractionEnabled, true)
            XCTAssertEqual(sut.cardViewController.items.button.showsActivityIndicator, false)
            finalizationExpectation.fulfill()
        }

        waitForExpectations(timeout: 10, handler: nil)
    }
    
    func test_cardNumberField_whenComplete_shouldPassFocusToExpiryDate() throws {
        // Given

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration()
        )
        
        setupRootViewController(sut.viewController)

        let cardNumberItemView: FormCardNumberItemView = try XCTUnwrap(sut.viewController.view.findView(with: "AdyenCard.FormCardNumberContainerItem.numberItem"))
        let expiryDateItemView: FormTextInputItemView = try XCTUnwrap(sut.viewController.view.findView(with: "AdyenCard.CardComponent.expiryDateItem"))

        // no focus change without panglength till max (19)
        
        var newResponse = BinLookupResponse(brands: [DetectedCardBrand(brand: .americanExpress)])
        sut.cardViewController.handleBinLookupResponse(newResponse)
        cardNumberItemView.becomeFirstResponder()
        
        XCTAssertTrue(cardNumberItemView.isFirstResponder)
        
        try populate(textItemView: cardNumberItemView, with: XCTUnwrap(Dummy.amexCard.number))
        
        wait(until: expiryDateItemView, at: \.isFirstResponder, is: false)
        wait(until: cardNumberItemView, at: \.isFirstResponder, is: true)
        
        // focus should change with pan length set
        newResponse = BinLookupResponse(brands: [DetectedCardBrand(brand: .americanExpress, panLength: 15)])
        sut.cardViewController.handleBinLookupResponse(newResponse)
        cardNumberItemView.becomeFirstResponder()
        
        wait(until: cardNumberItemView, at: \.isFirstResponder, is: true)
        
        try populate(textItemView: cardNumberItemView, with: XCTUnwrap(Dummy.amexCard.number))
        
        wait(until: cardNumberItemView, at: \.isFirstResponder, is: false)
        wait(until: expiryDateItemView, at: \.isFirstResponder, is: true)

        // focus should also change when reaching default max length 19
        newResponse = BinLookupResponse(brands: [DetectedCardBrand(brand: .maestro)])
        sut.cardViewController.handleBinLookupResponse(newResponse)
        cardNumberItemView.becomeFirstResponder()
        
        wait(until: cardNumberItemView, at: \.isFirstResponder, is: true)
        
        populate(textItemView: cardNumberItemView, with: "6771830000000000006")
        
        wait(until: cardNumberItemView, at: \.isFirstResponder, is: false)
        wait(until: expiryDateItemView, at: \.isFirstResponder, is: true)
    }

    func test_expiryDateField_whenComplete_shouldPassFocusToSecurityCode() throws {
        // Given
        
        let configuration = CardConfiguration()
        let component = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )

        let viewController = component.viewController
        
        setupRootViewController(component.viewController)
        
        let view: UIView = component.viewController.view
        let expiryDateItemView: FormTextInputItemView = try XCTUnwrap(view.findView(with: "AdyenCard.CardComponent.expiryDateItem"))
        let securityCodeItemView: FormTextItemView<FormCardSecurityCodeItem> = try XCTUnwrap(view.findView(with: "AdyenCard.CardComponent.securityCodeItem"))
        
        expiryDateItemView.becomeFirstResponder()
        self.append(textItemView: expiryDateItemView, with: "3")
        
        wait(until: expiryDateItemView, at: \.textField.isFirstResponder, is: true)
        
        self.append(textItemView: expiryDateItemView, with: "3")
        self.append(textItemView: expiryDateItemView, with: "0")
        
        wait(until: expiryDateItemView, at: \.textField.isFirstResponder, is: false)
        XCTAssertTrue(securityCodeItemView.textField.isFirstResponder)
    }

    func test_KCPFields_whenKoreanCard_shouldShowTaxAndPasswordFields() throws {
        // Given
        var configuration = CardConfiguration()
        configuration.koreanAuthenticationVisibility = .auto
        let cardBrandProviderMock = BinInfoProviderMock()
        cardBrandProviderMock.onFetch = {
            $0(BinLookupResponse(
                brands: [DetectedCardBrand(brand: .koreanLocalCard)],
                issuingCountryCode: "KR"
            ))
        }

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration,
            binProvider: cardBrandProviderMock
        )
        setupRootViewController(sut.viewController)

        let delegate = PaymentComponentDelegateMock()
        sut.delegate = delegate

        delegate.onDidFail = { error, component in XCTFail("should not fail") }
        
        let taxNumberItemView: FormTextInputItemView = try XCTUnwrap(sut.viewController.view.findView(with: "AdyenCard.CardComponent.additionalAuthCodeItem"))
        let passwordItemView: FormTextInputItemView = try XCTUnwrap(sut.viewController.view.findView(with: "AdyenCard.CardComponent.additionalAuthPasswordItem"))
        
        wait(until: taxNumberItemView, at: \.isHidden, is: true)
        wait(until: passwordItemView, at: \.isHidden, is: true)

        self.fillCard(on: sut.viewController.view, with: Dummy.kcpCard)

        wait(until: taxNumberItemView, at: \.titleLabel.text, is: "Birthdate or Corporate registration number")
        wait(until: taxNumberItemView, at: \.isHidden, is: false)
        
        wait(until: passwordItemView, at: \.titleLabel.text, is: "First 2 digits of card password")
        wait(until: passwordItemView, at: \.isHidden, is: false)

        self.populate(textItemView: taxNumberItemView, with: "121212")
        self.populate(textItemView: passwordItemView, with: "12")

        self.tapSubmitButton(on: sut.viewController.view)

        XCTAssertEqual(delegate.didSubmitCallsCount, 1)
        let arguments = try XCTUnwrap(delegate.didSubmitReceivedArguments)
        XCTAssertTrue(arguments.component === sut)
        let paymentDetails = arguments.data.paymentMethod as? CardDetails
        XCTAssertNotNil(paymentDetails)

        XCTAssertNotEqual(paymentDetails?.password, "12")
        XCTAssertTrue(try XCTUnwrap(paymentDetails?.password?.starts(with: "eyJhbGciOiJSU0EtT0FFUC0yNTYiLCJlbmMiOiJBMjU2Q0JDLUhTNTEyIiwidmVyc2lvbiI6IjEifQ")))
        XCTAssertEqual(paymentDetails?.taxNumber, "121212")

        sut.stopLoading()
    }

    func test_brazilSSNField_withAutoMode_shouldShowBasedOnBinResponse() throws {
        // Given
        var configuration = CardConfiguration()
        configuration.socialSecurityNumberVisibility = .auto
        let cardBrandProviderMock = BinInfoProviderMock()
        cardBrandProviderMock.onFetch = {
            $0(BinLookupResponse(
                brands: [DetectedCardBrand(brand: .elo, showSocialSecurityNumber: true)],
                issuingCountryCode: "BR"
            ))
        }

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration,
            binProvider: cardBrandProviderMock
        )
        setupRootViewController(sut.viewController)

        let delegate = PaymentComponentDelegateMock()
        sut.delegate = delegate

        delegate.onDidFail = { error, component in XCTFail("should not fail") }

        let brazilSSNItemView: FormTextInputItemView = try XCTUnwrap(sut.viewController.view.findView(with: "AdyenCard.CardComponent.socialSecurityNumberItem"))
        XCTAssertTrue(brazilSSNItemView.isHidden)

        fillCard(on: sut.viewController.view, with: Dummy.visaCard)

        wait(until: brazilSSNItemView, at: \.titleLabel.text, is: "CPF/CNPJ")
        wait(until: brazilSSNItemView, at: \.isHidden, is: false)
        
        populate(textItemView: brazilSSNItemView, with: "123.123.123-12")

        tapSubmitButton(on: sut.viewController.view)

        XCTAssertEqual(delegate.didSubmitCallsCount, 1)
        let arguments = try XCTUnwrap(delegate.didSubmitReceivedArguments)
        XCTAssertTrue(arguments.component === sut)
        let paymentDetails = arguments.data.paymentMethod as? CardDetails
        XCTAssertNotNil(paymentDetails)
        XCTAssertEqual(paymentDetails?.socialSecurityNumber, "12312312312")

        sut.stopLoading()
        
        let newResponse = BinLookupResponse(brands: [DetectedCardBrand(brand: .elo, showSocialSecurityNumber: false)])
        sut.cardViewController.handleBinLookupResponse(newResponse)

        wait(until: brazilSSNItemView, at: \.isHidden, is: true)
    }
    
    func test_brazilSSNField_withHideMode_shouldNotBeVisible() {
        var configuration = CardConfiguration()
        configuration.socialSecurityNumberVisibility = .hide

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )
        
        let brazilSSNItemView: FormTextInputItemView? = sut.viewController.view.findView(with: "AdyenCard.CardComponent.socialSecurityNumberItem")
        XCTAssertNil(brazilSSNItemView)
        
        // config is always hide, so item is not added to view
        let newResponse = BinLookupResponse(brands: [DetectedCardBrand(brand: .elo, showSocialSecurityNumber: true)])
        sut.cardViewController.handleBinLookupResponse(newResponse)
        
        XCTAssertNil(brazilSSNItemView)
    }
    
    func test_brazilSSNField_withShowMode_shouldAlwaysBeVisible() throws {
        let method = CardPaymentMethod(type: .bcmc, name: "Test name", fundingSource: .credit, brands: [.visa, .americanExpress, .masterCard, .elo])

        var configuration = CardConfiguration()
        configuration.socialSecurityNumberVisibility = .show

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )
        
        let brazilSSNItemView: FormTextInputItemView? = sut.viewController.view.findView(with: "AdyenCard.CardComponent.socialSecurityNumberItem")
        XCTAssertFalse(try XCTUnwrap(brazilSSNItemView?.isHidden))
        
        // config is always show, so bin response is ignored
        let newResponse = BinLookupResponse(brands: [DetectedCardBrand(brand: .elo, showSocialSecurityNumber: false)])
        sut.cardViewController.handleBinLookupResponse(newResponse)
        
        XCTAssertFalse(try XCTUnwrap(brazilSSNItemView?.isHidden))
    }

    func test_cardNumberValidation_withLuhnCheckEnabled_shouldValidateChecksum() {
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration()
        )
        
        let brands = [
            DetectedCardBrand(brand: .visa, isLuhnCheckEnabled: true),
            DetectedCardBrand(brand: .masterCard, isLuhnCheckEnabled: false)
        ]
        
        let cardNumberItem = sut.cardViewController.items.numberContainerItem.numberItem
        cardNumberItem.update(brands: brands)
        cardNumberItem.value = "4111 1111 1111"
        XCTAssertFalse(cardNumberItem.isValid())
        cardNumberItem.value = "4111 1111 1111 1111"
        XCTAssertTrue(cardNumberItem.isValid())

        cardNumberItem.selectBrand(from: .secondary)
        XCTAssertTrue(cardNumberItem.isValid())
        cardNumberItem.value = "4111 1111 1111"
        XCTAssertTrue(cardNumberItem.isValid())
    }
    
    func test_cardLogos_whenValidCardEntered_shouldHideSupportedLogos() throws {

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration()
        )
        
        XCTAssertTrue(sut.cardViewController.items.numberContainerItem.showSupportedCardBrandLogos)
        
        setupRootViewController(sut.viewController)
        
        let supportedCardLogosItemId = "AdyenCard.CardComponent.numberContainerItem.supportedCardLogosItem"
        
        let supportedCardLogosItem: FormCardLogosItemView = try XCTUnwrap(sut.viewController.view.findView(with: supportedCardLogosItemId))
        XCTAssertFalse(supportedCardLogosItem.isHidden)
        
        // Valid input
        
        fillCard(on: sut.viewController.view, with: Dummy.visaCard)
        
        let binResponse = BinLookupResponse(brands: [DetectedCardBrand(brand: .visa, isSupported: true)])
        sut.cardViewController.handleBinLookupResponse(binResponse)

        wait(until: supportedCardLogosItem, at: \.isHidden, is: true)
    }

    func test_cardLogos_emptyBinLookupWithValidNumber_keepsSupportedLogosVisible() throws {
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration()
        )

        setupRootViewController(sut.viewController)

        let cardNumberItemView: FormCardNumberItemView = try XCTUnwrap(sut.viewController.view.findView(with: "AdyenCard.FormCardNumberContainerItem.numberItem"))
        let supportedCardLogosItem: FormCardLogosItemView = try XCTUnwrap(sut.viewController.view.findView(with: "AdyenCard.CardComponent.numberContainerItem.supportedCardLogosItem"))

        populate(textItemView: cardNumberItemView, with: "36070500001020")
        sut.cardViewController.handleBinLookupResponse(BinLookupResponse(brands: [], isCreatedLocally: false))

        XCTAssertTrue(sut.cardViewController.items.numberContainerItem.numberItem.isValid())
        wait(until: supportedCardLogosItem, at: \.isHidden, is: false)

        sut.cardViewController.handleBinLookupResponse(
            BinLookupResponse(brands: [DetectedCardBrand(brand: .diners, isSupported: true)], isCreatedLocally: false)
        )
        wait(until: supportedCardLogosItem, at: \.isHidden, is: true)

        sut.cardViewController.handleBinLookupResponse(BinLookupResponse(brands: [], isCreatedLocally: false))
        wait(until: supportedCardLogosItem, at: \.isHidden, is: false)
    }

    func test_securityCodeField_withDifferentCVCPolicies_shouldUpdateDisplayMode() {
        let brands = [
            DetectedCardBrand(brand: .visa, cvcPolicy: .required),
            DetectedCardBrand(brand: .americanExpress, cvcPolicy: .optional),
            DetectedCardBrand(brand: .masterCard, cvcPolicy: .hidden)
        ]

        let method = CardPaymentMethod(
            type: .scheme,
            name: "Test name",
            fundingSource: .credit,
            brands: [.visa, .americanExpress, .masterCard]
        )
        let config = CardConfiguration()
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: config
        )

        let cvcItem = sut.cardViewController.items.securityCodeItem
        cvcItem.value = ""
        cvcItem.displayMode = brands[0].securityCodeItemDisplayMode
        XCTAssertFalse(cvcItem.isValid())
        cvcItem.value = "1"
        XCTAssertFalse(cvcItem.isValid())
        cvcItem.value = "123"
        XCTAssertTrue(cvcItem.isValid())

        cvcItem.displayMode = brands[1].securityCodeItemDisplayMode
        XCTAssertTrue(cvcItem.isValid())
        cvcItem.value = "1"
        XCTAssertFalse(cvcItem.isValid())
        cvcItem.value = "" // no value or correct value (3-4 digits) is valid
        XCTAssertTrue(cvcItem.isValid())
        
        cvcItem.displayMode = brands[2].securityCodeItemDisplayMode
        XCTAssertTrue(cvcItem.isValid())
        cvcItem.value = "1"
        XCTAssertTrue(cvcItem.isValid())
        cvcItem.value = ""
        XCTAssertTrue(cvcItem.isValid())
        
        cvcItem.displayMode = .required
        cvcItem.value = "123"
        cvcItem.displayMode = .hidden
        XCTAssertEqual(cvcItem.value, "")
    }

    func test_expiryDateField_withDifferentPolicies_shouldUpdateOptionality() {
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration()
        )
        
        let brands = [
            DetectedCardBrand(brand: .visa, expiryDatePolicy: .required),
            DetectedCardBrand(brand: .americanExpress, expiryDatePolicy: .optional),
            DetectedCardBrand(brand: .masterCard, expiryDatePolicy: .hidden)
        ]
        
        let expDateItem = sut.cardViewController.items.expiryDateItem
        expDateItem.value = ""
        expDateItem.isOptional = brands[0].isExpiryDateOptional
        // mixed means non option, valid value must be entered
        XCTAssertFalse(expDateItem.isValid())
        expDateItem.value = "1"
        XCTAssertFalse(expDateItem.isValid())
        XCTAssertEqual(sut.cardViewController.card.expiryYear, "20")
        XCTAssertEqual(sut.cardViewController.card.expiryMonth, "1")
        expDateItem.value = "0234"
        XCTAssertTrue(expDateItem.isValid())
        XCTAssertEqual(sut.cardViewController.card.expiryYear, "2034")
        XCTAssertEqual(sut.cardViewController.card.expiryMonth, "02")

        expDateItem.isOptional = brands[1].isExpiryDateOptional
        XCTAssertTrue(expDateItem.isValid())
        expDateItem.value = "1"
        XCTAssertEqual(sut.cardViewController.card.expiryYear, "20")
        XCTAssertEqual(sut.cardViewController.card.expiryMonth, "1")
        XCTAssertFalse(expDateItem.isValid())
        // no value or correct value (3-4 digits) is valid
        expDateItem.value = ""
        XCTAssertNil(sut.cardViewController.card.expiryYear)
        XCTAssertNil(sut.cardViewController.card.expiryMonth)
        XCTAssertTrue(expDateItem.isValid())
    }
    
    func test_installments_shouldEncodeCorrectly() throws {
        
        let installments = Installments(totalMonths: 12, plan: .regular)
        
        let installmentsData = try JSONEncoder().encode(installments)
        let decodedInstallments = try XCTUnwrap(JSONSerialization.jsonObject(with: installmentsData) as? [String: Any])
        
        XCTAssertEqual(decodedInstallments["value"] as? Int, installments.totalMonths)
        XCTAssertEqual(decodedInstallments["plan"] as? String, installments.plan.rawValue)
    }
    
    func test_installmentsField_withDefaultAndCardBasedOptions_shouldShowCorrectOptions() throws {
        let cardBasedInstallmentOptions: [CardBrand: InstallmentOptions] = [
            .visa:
                InstallmentOptions(maxInstallments: 8, plans: [.regular, .revolving])
        ]
        let defaultInstallmentOptions = InstallmentOptions(values: [3, 6, 9, 12])

        var configuration = CardConfiguration()
        configuration.installmentConfiguration = InstallmentConfiguration(
            defaultOptions: defaultInstallmentOptions,
            cardBasedOptions: cardBasedInstallmentOptions
        )
        let cardBrandProviderMock = BinInfoProviderMock()

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration,
            binProvider: cardBrandProviderMock
        )
        setupRootViewController(sut.viewController)

        let installmentsItem = try XCTUnwrap(sut.cardViewController.items.installmentsItem)
        XCTAssertEqual(installmentsItem.title, localizedString(.cardInstallmentsPickerTitle, nil))
        XCTAssertEqual(installmentsItem.placeholder, localizedString(.cardInstallmentsOneTimeDescription, nil))
        XCTAssertEqual(installmentsItem.configuration.title, localizedString(.cardInstallmentsPickerTitle, nil))
        XCTAssertEqual(installmentsItem.configuration.subtitle, localizedString(.cardInstallmentsPickerDescription, nil))
        XCTAssertFalse(installmentsItem.configuration.isSearchEnabled)
        XCTAssertEqual(installmentsItem.formattedValue, "One time payment")
        XCTAssertFalse(installmentsItem.isHidden.wrappedValue)

        installmentsItem.update(cardBrand: .visa)
        XCTAssertEqual(installmentsItem.selectableValues.count, 9)
        XCTAssertEqual(installmentsItem.selectableValues[0].subtitle, "Pay the full amount today")
        XCTAssertEqual(installmentsItem.selectableValues[1].subtitle, "Predetermined amount each month")
        XCTAssertEqual(installmentsItem.selectableValues[2].title, "2 Installments")
        XCTAssertEqual(installmentsItem.selectableValues[2].subtitle, "2 monthly payments")
        installmentsItem.value = installmentsItem.selectableValues[2]
        XCTAssertEqual(installmentsItem.formattedValue, "2 Installments")
        XCTAssertNotNil(sut.cardViewController.installments)

        installmentsItem.update(cardBrand: .americanExpress)
        XCTAssertEqual(installmentsItem.selectableValues.count, 5)
        XCTAssertFalse(installmentsItem.isHidden.wrappedValue)
        XCTAssertNil(sut.cardViewController.installments)
        XCTAssertEqual(installmentsItem.formattedValue, "One time payment")
        installmentsItem.value = installmentsItem.selectableValues[2]
        XCTAssertEqual(installmentsItem.formattedValue, "6 Installments")
        XCTAssertNotNil(sut.cardViewController.installments)

        // nil card type refers to default options if exists
        installmentsItem.update(cardBrand: nil)
        XCTAssertEqual(installmentsItem.selectableValues.count, 5)
        XCTAssertFalse(installmentsItem.isHidden.wrappedValue)
        XCTAssertEqual(installmentsItem.formattedValue, "One time payment")
        XCTAssertNil(sut.cardViewController.installments)
    }

    func test_installmentsField_whenSelectionChanges_shouldUpdateFooterWithSelectedSubtitle() throws {
        var configuration = CardConfiguration()
        configuration.installmentConfiguration = InstallmentConfiguration(
            defaultOptions: InstallmentOptions(values: [2], plans: [.regular, .revolving])
        )

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )
        setupRootViewController(sut.viewController)

        let installmentsItem = try XCTUnwrap(sut.cardViewController.items.installmentsItem)
        let identifier = try XCTUnwrap(installmentsItem.identifier)
        let installmentsItemView: FormPickerItemView<InstallmentElement> = try XCTUnwrap(
            sut.cardViewController.view.findView(with: identifier)
        )

        XCTAssertEqual(installmentsItemView.footerLabel.text, "Pay the full amount today")
        XCTAssertFalse(installmentsItemView.footerLabel.isHidden)

        installmentsItem.value = installmentsItem.selectableValues[1]
        XCTAssertEqual(installmentsItemView.footerLabel.text, "Predetermined amount each month")

        installmentsItem.value = installmentsItem.selectableValues[2]
        XCTAssertEqual(installmentsItemView.footerLabel.text, "2 monthly payments")

        installmentsItem.resetValue()
        XCTAssertEqual(installmentsItemView.footerLabel.text, "Pay the full amount today")
    }

    func test_installmentElement_withInvalidMonthValue_shouldUseDescriptionWithoutAmount() {
        let sut = InstallmentElement(
            kind: .month(.init(
                monthValue: 0,
                amount: Amount(value: 100, currencyCode: "EUR"),
                showAmount: true
            )),
            localizationParameters: nil
        )

        XCTAssertEqual(sut.subtitle, "0 monthly payments")
    }

    func test_installmentElement_withAmountDisplayEnabledAndMissingAmount_shouldUseDescriptionWithoutAmount() {
        let sut = InstallmentElement(
            kind: .month(.init(
                monthValue: 2,
                amount: nil,
                showAmount: true
            )),
            localizationParameters: nil
        )

        XCTAssertEqual(sut.title, "2 Installments")
        XCTAssertEqual(sut.subtitle, "2 monthly payments")
    }

    func test_installmentsSection_withDecodedInvalidMonths_shouldHideEntireSection() throws {
        let json = """
        {
            "card": {
                "plans": ["regular"],
                "values": [0, 1]
            }
        }
        """
        var configuration = CardConfiguration()
        configuration.installmentConfiguration = try JSONDecoder().decode(
            InstallmentConfiguration.self,
            from: XCTUnwrap(json.data(using: .utf8))
        )

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )
        setupRootViewController(sut.viewController)

        let installmentsItem = try XCTUnwrap(sut.cardViewController.items.installmentsItem)
        let headerTitle = localizedString(.cardInstallmentsTitle, sut.configuration.localizationParameters)
        let sectionView = try XCTUnwrap(
            sectionHeaderView(containing: headerTitle, in: sut.cardViewController.view)
        )

        XCTAssertTrue(sectionView.isHidden)
        XCTAssertEqual(installmentsItem.selectableValues.count, 1)
        XCTAssertEqual(installmentsItem.formattedValue, "One time payment")
        XCTAssertNil(sut.cardViewController.installments)
    }

    func test_installmentsSection_withDecodedRevolvingOnlyOptions_shouldAllowRevolvingPayment() throws {
        let json = """
        {
            "card": {
                "plans": ["revolving"],
                "values": []
            }
        }
        """
        var configuration = CardConfiguration()
        configuration.installmentConfiguration = try JSONDecoder().decode(
            InstallmentConfiguration.self,
            from: XCTUnwrap(json.data(using: .utf8))
        )

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )
        setupRootViewController(sut.viewController)

        let installmentsItem = try XCTUnwrap(sut.cardViewController.items.installmentsItem)
        let headerTitle = localizedString(.cardInstallmentsTitle, sut.configuration.localizationParameters)
        let sectionView = try XCTUnwrap(
            sectionHeaderView(containing: headerTitle, in: sut.cardViewController.view)
        )

        XCTAssertFalse(sectionView.isHidden)
        XCTAssertEqual(installmentsItem.selectableValues.count, 2)
        XCTAssertEqual(installmentsItem.formattedValue, "One time payment")
        XCTAssertNil(sut.cardViewController.installments)

        let revolvingOption = try XCTUnwrap(
            installmentsItem.selectableValues.first { $0.identifier == Installments.Plan.revolving.rawValue }
        )
        installmentsItem.value = revolvingOption

        XCTAssertEqual(installmentsItem.formattedValue, "Revolving payment")
        XCTAssertEqual(installmentsItem.value?.subtitle, "Predetermined amount each month")
        XCTAssertEqual(
            sut.cardViewController.installments,
            Installments(totalMonths: 1, plan: .revolving)
        )
    }

    func test_installmentsField_withLocalizationProvider_shouldRenderAndroidAlignedOverrides() throws {
        let sectionTitle = "Choose a payment plan"
        let oneTimeTitle = "Pay once"
        let revolvingTitle = "Pay flexibly"
        let regularTitle = "%@ parts"
        let pickerTitle = "Payment schedule"
        let pickerDescription = "Choose how to split this payment."
        let oneTimeDescription = "Pay everything now."
        let revolvingDescription = "Choose the amount paid each month."
        let regularDescription = "%@ scheduled payments"
        let regularDescriptionWithPrice = "%@ scheduled payments of %@"
        let provider = CardLocalizationProviderMock(values: [
            .cardInstallmentsTitle: sectionTitle,
            .cardInstallmentsOneTime: oneTimeTitle,
            .cardInstallmentsRevolving: revolvingTitle,
            .cardInstallmentsRegular: regularTitle,
            .cardInstallmentsPickerTitle: pickerTitle,
            .cardInstallmentsPickerDescription: pickerDescription,
            .cardInstallmentsOneTimeDescription: oneTimeDescription,
            .cardInstallmentsRevolvingDescription: revolvingDescription,
            .cardInstallmentsRegularDescription: regularDescription,
            .cardInstallmentsRegularDescriptionWithPrice: regularDescriptionWithPrice
        ])
        var configuration = CardConfiguration()
        configuration.localizationProvider = provider
        configuration.installmentConfiguration = InstallmentConfiguration(
            defaultOptions: InstallmentOptions(values: [2], plans: [.regular, .revolving]),
            showInstallmentAmount: true
        )

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )
        setupRootViewController(sut.viewController)

        let installmentsItem = try XCTUnwrap(sut.cardViewController.items.installmentsItem)
        XCTAssertEqual(installmentsItem.title, pickerTitle)
        XCTAssertEqual(installmentsItem.configuration.title, pickerTitle)
        XCTAssertEqual(installmentsItem.configuration.subtitle, pickerDescription)
        XCTAssertEqual(installmentsItem.formattedValue, oneTimeTitle)
        XCTAssertEqual(installmentsItem.selectableValues[0].subtitle, oneTimeDescription)
        XCTAssertEqual(installmentsItem.selectableValues[1].title, revolvingTitle)
        XCTAssertEqual(installmentsItem.selectableValues[1].subtitle, revolvingDescription)
        XCTAssertEqual(installmentsItem.selectableValues[2].title, "2 parts")
        XCTAssertEqual(installmentsItem.selectableValues[2].subtitle, "2 scheduled payments of €0.50")

        let regularInstallmentWithoutPrice = InstallmentElement(
            kind: .month(.init(monthValue: 2, amount: nil, showAmount: false)),
            localizationParameters: installmentsItem.localizationParameters
        )
        XCTAssertEqual(regularInstallmentWithoutPrice.subtitle, "2 scheduled payments")
        XCTAssertNotNil(sectionHeaderView(containing: sectionTitle, in: sut.cardViewController.view))
    }
    
    func test_installmentsSection_whenBrandOptionsChange_shouldToggleEntireSectionVisibility() throws {
        // Given a configuration where one brand has installment options and another brand has none.
        let cardBasedInstallmentOptions: [CardBrand: InstallmentOptions] = [
            .visa: InstallmentOptions(values: [2, 3])
        ]
        var configuration = CardConfiguration()
        configuration.installmentConfiguration = InstallmentConfiguration(cardBasedOptions: cardBasedInstallmentOptions)

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )
        setupRootViewController(sut.viewController)

        let headerTitle = localizedString(.cardInstallmentsTitle, sut.configuration.localizationParameters)
        let sectionView = try XCTUnwrap(
            sectionHeaderView(containing: headerTitle, in: sut.cardViewController.view)
        )

        // When the selected brand has installment options, the section renders with its header.
        sut.cardViewController.items.installmentsItem?.update(cardBrand: .visa)
        wait(until: { sectionView.isHidden == false }, timeout: 5)
        XCTAssertFalse(try XCTUnwrap(sut.cardViewController.items.installmentsItem?.isHidden.wrappedValue))
        XCTAssertTrue(containsLabel(withText: headerTitle, in: sectionView))

        // When switching to a brand without options, the entire section (header + field) hides.
        sut.cardViewController.items.installmentsItem?.update(cardBrand: .masterCard)
        wait(until: { sectionView.isHidden == true }, timeout: 5)
        XCTAssertTrue(try XCTUnwrap(sut.cardViewController.items.installmentsItem?.isHidden.wrappedValue))

        // When switching back to a brand with options, the section becomes visible again.
        sut.cardViewController.items.installmentsItem?.update(cardBrand: .visa)
        wait(until: { sectionView.isHidden == false }, timeout: 5)
        XCTAssertFalse(try XCTUnwrap(sut.cardViewController.items.installmentsItem?.isHidden.wrappedValue))
    }

    private func sectionHeaderView(containing text: String, in view: UIView) -> FormSectionHeaderItemView? {
        if let sectionView = view as? FormSectionHeaderItemView, containsLabel(withText: text, in: sectionView) {
            return sectionView
        }
        for subview in view.subviews {
            if let found = sectionHeaderView(containing: text, in: subview) {
                return found
            }
        }
        return nil
    }

    private func containsLabel(withText text: String, in view: UIView) -> Bool {
        if let label = view as? UILabel, label.text == text {
            return true
        }
        return view.subviews.contains { containsLabel(withText: text, in: $0) }
    }

    func test_installmentsField_withDefaultOptions_shouldShowDefaultOptions() throws {
        let defaultInstallmentOptions = InstallmentOptions(values: [3, 6, 9, 12])
        var configuration = CardConfiguration()
        configuration.installmentConfiguration = InstallmentConfiguration(defaultOptions: defaultInstallmentOptions)
        let cardBrandProviderMock = BinInfoProviderMock()

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration,
            binProvider: cardBrandProviderMock
        )
        setupRootViewController(sut.viewController)

        let installmentsItem = try XCTUnwrap(sut.cardViewController.items.installmentsItem)
        XCTAssertEqual(installmentsItem.title, localizedString(.cardInstallmentsPickerTitle, nil))
        XCTAssertEqual(installmentsItem.placeholder, localizedString(.cardInstallmentsOneTimeDescription, nil))
        XCTAssertEqual(installmentsItem.formattedValue, "One time payment")
        XCTAssertFalse(installmentsItem.isHidden.wrappedValue)

        installmentsItem.update(cardBrand: .americanExpress)
        XCTAssertEqual(installmentsItem.selectableValues.count, 5)
        XCTAssertFalse(installmentsItem.isHidden.wrappedValue)
        XCTAssertNil(sut.cardViewController.installments)
        XCTAssertEqual(installmentsItem.formattedValue, "One time payment")

        installmentsItem.value = installmentsItem.selectableValues[2]
        XCTAssertEqual(installmentsItem.formattedValue, "6 Installments")
        XCTAssertNotNil(sut.cardViewController.installments)

        installmentsItem.update(cardBrand: .visa)
        XCTAssertEqual(installmentsItem.selectableValues.count, 5)
        XCTAssertEqual(installmentsItem.formattedValue, "One time payment")
        XCTAssertNil(sut.cardViewController.installments)
    }

    func test_installmentsField_withCardBasedOptions_shouldShowCardSpecificOptions() throws {
        let cardBasedInstallmentOptions: [CardBrand: InstallmentOptions] = [
            .visa:
                InstallmentOptions(maxInstallments: 8, plans: [.regular, .revolving])
        ]
        var configuration = CardConfiguration()
        configuration.installmentConfiguration = InstallmentConfiguration(cardBasedOptions: cardBasedInstallmentOptions)
        let cardBrandProviderMock = BinInfoProviderMock()

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration,
            binProvider: cardBrandProviderMock
        )
        setupRootViewController(sut.viewController)

        let installmentsItem = try XCTUnwrap(sut.cardViewController.items.installmentsItem)
        XCTAssertEqual(installmentsItem.title, localizedString(.cardInstallmentsPickerTitle, nil))
        XCTAssertEqual(installmentsItem.placeholder, localizedString(.cardInstallmentsOneTimeDescription, nil))
        XCTAssertEqual(installmentsItem.formattedValue, "One time payment")
        XCTAssertTrue(installmentsItem.isHidden.wrappedValue)

        installmentsItem.update(cardBrand: .americanExpress)
        XCTAssertEqual(installmentsItem.selectableValues.count, 1)
        XCTAssertTrue(installmentsItem.isHidden.wrappedValue)
        XCTAssertNil(sut.cardViewController.installments)
        XCTAssertEqual(installmentsItem.formattedValue, "One time payment")

        // set card type one that has installment options
        installmentsItem.update(cardBrand: .visa)
        XCTAssertEqual(installmentsItem.selectableValues.count, 9)
        XCTAssertFalse(installmentsItem.isHidden.wrappedValue)
        XCTAssertEqual(installmentsItem.formattedValue, "One time payment")
        XCTAssertNil(sut.cardViewController.installments)

        installmentsItem.value = installmentsItem.selectableValues[2]
        XCTAssertEqual(installmentsItem.formattedValue, "2 Installments")
        XCTAssertNotNil(sut.cardViewController.installments)

        installmentsItem.value = installmentsItem.selectableValues[1]
        XCTAssertEqual(installmentsItem.formattedValue, "Revolving payment")
        XCTAssertNotNil(sut.cardViewController.installments)

        // nil card type means no options since there is no default option
        installmentsItem.update(cardBrand: nil)
        XCTAssertEqual(installmentsItem.selectableValues.count, 1)
        XCTAssertTrue(installmentsItem.isHidden.wrappedValue)
        XCTAssertEqual(installmentsItem.formattedValue, "One time payment")
    }

    func test_installmentsField_withAmountShown_shouldDisplayInstallmentAmounts() throws {
        let cardBasedInstallmentOptions: [CardBrand: InstallmentOptions] = [
            .visa:
                InstallmentOptions(maxInstallments: 8, plans: [.regular, .revolving])
        ]

        var configuration = CardConfiguration()
        configuration.installmentConfiguration = InstallmentConfiguration(cardBasedOptions: cardBasedInstallmentOptions, showInstallmentAmount: true)
        let cardBrandProviderMock = BinInfoProviderMock()

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration,
            binProvider: cardBrandProviderMock
        )
        setupRootViewController(sut.viewController)

        let installmentsItem = try XCTUnwrap(sut.cardViewController.items.installmentsItem)
        XCTAssertEqual(installmentsItem.title, localizedString(.cardInstallmentsPickerTitle, nil))
        XCTAssertEqual(installmentsItem.placeholder, localizedString(.cardInstallmentsOneTimeDescription, nil))
        XCTAssertEqual(installmentsItem.formattedValue, "One time payment")
        XCTAssertTrue(installmentsItem.isHidden.wrappedValue)

        installmentsItem.update(cardBrand: .americanExpress)
        XCTAssertEqual(installmentsItem.selectableValues.count, 1)
        XCTAssertTrue(installmentsItem.isHidden.wrappedValue)
        XCTAssertNil(sut.cardViewController.installments)
        XCTAssertEqual(installmentsItem.formattedValue, "One time payment")

        // set card type one that has installment options
        installmentsItem.update(cardBrand: .visa)
        XCTAssertEqual(installmentsItem.selectableValues.count, 9)
        XCTAssertFalse(installmentsItem.isHidden.wrappedValue)
        XCTAssertEqual(installmentsItem.formattedValue, "One time payment")
        XCTAssertNil(sut.cardViewController.installments)

        installmentsItem.value = installmentsItem.selectableValues[2]
        XCTAssertEqual(installmentsItem.formattedValue, "2 Installments")
        XCTAssertEqual(installmentsItem.value?.subtitle, "2 monthly payments of €0.50")
        XCTAssertNotNil(sut.cardViewController.installments)

        installmentsItem.value = installmentsItem.selectableValues[3]
        XCTAssertEqual(installmentsItem.formattedValue, "3 Installments")
        XCTAssertEqual(installmentsItem.value?.subtitle, "3 monthly payments of €0.33")
        XCTAssertNotNil(sut.cardViewController.installments)

        installmentsItem.value = installmentsItem.selectableValues[4]
        XCTAssertEqual(installmentsItem.formattedValue, "4 Installments")
        XCTAssertEqual(installmentsItem.value?.subtitle, "4 monthly payments of €0.25")
        XCTAssertNotNil(sut.cardViewController.installments)

        // nil card type means no options since there is no default option
        installmentsItem.update(cardBrand: nil)
        XCTAssertEqual(installmentsItem.selectableValues.count, 1)
        XCTAssertTrue(installmentsItem.isHidden.wrappedValue)
        XCTAssertEqual(installmentsItem.formattedValue, "One time payment")
    }

    func test_installmentsField_whenCardBrandChanges_shouldResetSelectionToOneTime() throws {
        let cardBasedInstallmentOptions: [CardBrand: InstallmentOptions] = [
            .visa: InstallmentOptions(maxInstallments: 8, plans: [.regular, .revolving]),
            .americanExpress: InstallmentOptions(maxInstallments: 3)
        ]
        var configuration = CardConfiguration()
        configuration.installmentConfiguration = InstallmentConfiguration(cardBasedOptions: cardBasedInstallmentOptions)
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration,
            binProvider: BinInfoProviderMock()
        )
        setupRootViewController(sut.viewController)

        let installmentsItem = try XCTUnwrap(sut.cardViewController.items.installmentsItem)

        // Pick a non-default option for the first brand
        installmentsItem.update(cardBrand: .visa)
        installmentsItem.value = installmentsItem.selectableValues[2]
        XCTAssertEqual(installmentsItem.formattedValue, "2 Installments")
        XCTAssertNotNil(sut.cardViewController.installments)

        // Switching to another brand that still has options resets the selection to one-time
        installmentsItem.update(cardBrand: .americanExpress)
        XCTAssertFalse(installmentsItem.isHidden.wrappedValue)
        XCTAssertEqual(installmentsItem.selectableValues.count, 3)
        XCTAssertEqual(installmentsItem.formattedValue, "One time payment")
        XCTAssertNil(sut.cardViewController.installments)
    }

    func test_installmentsField_whenSameCardBrandReassigned_shouldKeepSelection() throws {
        let cardBasedInstallmentOptions: [CardBrand: InstallmentOptions] = [
            .visa: InstallmentOptions(maxInstallments: 8, plans: [.regular, .revolving])
        ]
        var configuration = CardConfiguration()
        configuration.installmentConfiguration = InstallmentConfiguration(cardBasedOptions: cardBasedInstallmentOptions)
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration,
            binProvider: BinInfoProviderMock()
        )
        setupRootViewController(sut.viewController)

        let installmentsItem = try XCTUnwrap(sut.cardViewController.items.installmentsItem)

        installmentsItem.update(cardBrand: .visa)
        installmentsItem.value = installmentsItem.selectableValues[2]
        XCTAssertEqual(installmentsItem.formattedValue, "2 Installments")
        XCTAssertNotNil(sut.cardViewController.installments)

        // Re-assigning the same brand (e.g. repeated BIN lookups) must not discard the selection
        installmentsItem.update(cardBrand: .visa)
        XCTAssertEqual(installmentsItem.formattedValue, "2 Installments")
        XCTAssertEqual(installmentsItem.selectableValues.count, 9)
        XCTAssertNotNil(sut.cardViewController.installments)
    }

    func test_installmentsField_withPreselectedValue_shouldPreselectMatchingOption() throws {
        var configuration = CardConfiguration()
        configuration.installmentConfiguration = InstallmentConfiguration(
            defaultOptions: InstallmentOptions(values: [2, 3], preselectedValue: 3)
        )

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )
        setupRootViewController(sut.viewController)

        let installmentsItem = try XCTUnwrap(sut.cardViewController.items.installmentsItem)
        XCTAssertFalse(installmentsItem.isHidden.wrappedValue)
        XCTAssertEqual(installmentsItem.formattedValue, "3 Installments")
        XCTAssertEqual(sut.cardViewController.installments, Installments(totalMonths: 3, plan: .regular))
    }

    func test_installmentsField_withUnavailablePreselectedValue_shouldFallBackToOneTime() throws {
        var configuration = CardConfiguration()
        configuration.installmentConfiguration = InstallmentConfiguration(
            defaultOptions: InstallmentOptions(values: [2, 3], preselectedValue: 5)
        )

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )
        setupRootViewController(sut.viewController)

        let installmentsItem = try XCTUnwrap(sut.cardViewController.items.installmentsItem)
        XCTAssertFalse(installmentsItem.isHidden.wrappedValue)
        XCTAssertEqual(installmentsItem.formattedValue, "One time payment")
        XCTAssertNil(sut.cardViewController.installments)
    }

    func test_installmentsField_withMaxInstallmentsOfTwo_shouldOfferOneTimeAndTwoInstallments() throws {
        let options = InstallmentOptions(maxInstallments: 2)
        XCTAssertEqual(options.values, [2])

        let sut = makeSUT(installmentConfiguration: InstallmentConfiguration(defaultOptions: options))
        setupRootViewController(sut.viewController)

        let installmentsItem = try XCTUnwrap(sut.cardViewController.items.installmentsItem)
        XCTAssertFalse(installmentsItem.isHidden.wrappedValue)
        XCTAssertEqual(
            installmentsItem.selectableValues.map(\.installmentValue),
            [nil, Installments(totalMonths: 2, plan: .regular)]
        )
    }

    func test_installmentsField_whenCardBrandChanges_shouldPreselectBrandPreselectedValue() throws {
        let cardBasedInstallmentOptions: [CardBrand: InstallmentOptions] = [
            .visa: InstallmentOptions(values: [2, 3], preselectedValue: 2),
            .americanExpress: InstallmentOptions(values: [2, 3])
        ]
        var configuration = CardConfiguration()
        configuration.installmentConfiguration = InstallmentConfiguration(cardBasedOptions: cardBasedInstallmentOptions)
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration,
            binProvider: BinInfoProviderMock()
        )
        setupRootViewController(sut.viewController)

        let installmentsItem = try XCTUnwrap(sut.cardViewController.items.installmentsItem)

        // The preselected value of the detected brand is selected
        installmentsItem.update(cardBrand: .visa)
        XCTAssertEqual(installmentsItem.formattedValue, "2 Installments")
        XCTAssertEqual(sut.cardViewController.installments, Installments(totalMonths: 2, plan: .regular))

        // Switching to a brand without a preselected value resets the selection to one-time
        installmentsItem.update(cardBrand: .americanExpress)
        XCTAssertEqual(installmentsItem.selectableValues.count, 3)
        XCTAssertEqual(installmentsItem.formattedValue, "One time payment")
        XCTAssertNil(sut.cardViewController.installments)
    }

    func test_installmentsField_withLocallyDetectedBrand_shouldNotShowCardBasedOptions() throws {
        let sut = makeSUT(installmentConfiguration: InstallmentConfiguration(
            cardBasedOptions: [.visa: InstallmentOptions(values: [2, 3])]
        ))
        setupRootViewController(sut.viewController)
        let installmentsItem = try XCTUnwrap(sut.cardViewController.items.installmentsItem)

        sut.cardViewController.handleBinLookupResponse(BinLookupResponse(brands: [DetectedCardBrand(brand: .visa, isReliable: false)]))

        XCTAssertTrue(installmentsItem.isHidden.wrappedValue)
        XCTAssertNil(sut.cardViewController.installments)
    }

    func test_installmentsField_whenBinLookupConfirmsLocallyDetectedBrand_shouldShowCardBasedOptions() throws {
        let sut = makeSUT(installmentConfiguration: InstallmentConfiguration(
            cardBasedOptions: [.visa: InstallmentOptions(values: [2, 3])]
        ))
        setupRootViewController(sut.viewController)
        let installmentsItem = try XCTUnwrap(sut.cardViewController.items.installmentsItem)

        sut.cardViewController.handleBinLookupResponse(BinLookupResponse(brands: [DetectedCardBrand(brand: .visa, isReliable: false)]))
        XCTAssertTrue(installmentsItem.isHidden.wrappedValue)

        // Same brand with otherwise identical properties, now confirmed by `/binLookup`
        sut.cardViewController.handleBinLookupResponse(BinLookupResponse(brands: [DetectedCardBrand(brand: .visa)], isCreatedLocally: false))
        XCTAssertFalse(installmentsItem.isHidden.wrappedValue)
        XCTAssertEqual(installmentsItem.selectableValues.count, 3)
    }

    func test_installmentsField_whenBrandFallsBackToLocalDetection_shouldShowDefaultOptions() throws {
        let sut = makeSUT(installmentConfiguration: InstallmentConfiguration(
            defaultOptions: InstallmentOptions(values: [2]),
            cardBasedOptions: [.visa: InstallmentOptions(values: [2, 3, 6])]
        ))
        setupRootViewController(sut.viewController)
        let installmentsItem = try XCTUnwrap(sut.cardViewController.items.installmentsItem)

        sut.cardViewController.handleBinLookupResponse(BinLookupResponse(brands: [DetectedCardBrand(brand: .visa)], isCreatedLocally: false))
        XCTAssertEqual(installmentsItem.selectableValues.count, 4)

        sut.cardViewController.handleBinLookupResponse(BinLookupResponse(brands: [DetectedCardBrand(brand: .visa, isReliable: false)]))
        XCTAssertFalse(installmentsItem.isHidden.wrappedValue)
        XCTAssertEqual(installmentsItem.selectableValues.count, 2)
    }

    func test_installmentsField_whenDualBrandSelectionChanges_shouldUpdateOptions() throws {
        let sut = makeSUT(installmentConfiguration: InstallmentConfiguration(
            cardBasedOptions: [.visa: InstallmentOptions(values: [2, 3], preselectedValue: 3)]
        ))
        setupRootViewController(sut.viewController)
        let installmentsItem = try XCTUnwrap(sut.cardViewController.items.installmentsItem)
        let numberItem = sut.cardViewController.items.numberContainerItem.numberItem
        let visa = DetectedCardBrand(brand: .visa)
        let carteBancaire = DetectedCardBrand(brand: .carteBancaire)
        let preselectedInstallments = Installments(totalMonths: 3, plan: .regular)

        sut.cardViewController.handleBinLookupResponse(
            BinLookupResponse(brands: [visa, carteBancaire], issuingCountryCode: "FR", isCreatedLocally: false)
        )
        XCTAssertFalse(installmentsItem.isHidden.wrappedValue)
        XCTAssertEqual(sut.cardViewController.installments, preselectedInstallments)

        numberItem.selectBrand(from: .secondary)
        XCTAssertTrue(installmentsItem.isHidden.wrappedValue)
        XCTAssertNil(sut.cardViewController.installments)

        numberItem.selectBrand(from: .primary)
        XCTAssertFalse(installmentsItem.isHidden.wrappedValue)
        XCTAssertEqual(installmentsItem.selectableValues.count, 3)
        XCTAssertEqual(sut.cardViewController.installments, preselectedInstallments)
    }

    func test_submit_withPreselectedInstallment_shouldIncludeInstallmentsInPaymentData() throws {
        let preselectedInstallments = Installments(totalMonths: 3, plan: .regular)
        let sut = makeSUT(installmentConfiguration: InstallmentConfiguration(
            defaultOptions: InstallmentOptions(values: [2, 3, 6], preselectedValue: preselectedInstallments.totalMonths)
        ))
        let delegate = PaymentComponentDelegateMock()
        sut.delegate = delegate
        setupRootViewController(sut.viewController)

        let view = try XCTUnwrap(sut.viewController.view)
        fillCard(on: view, with: Dummy.visaCard)
        tapSubmitButton(on: view)

        XCTAssertEqual(delegate.didSubmitCallsCount, 1)
        let data = try XCTUnwrap(delegate.didSubmitReceivedArguments?.data)
        XCTAssertEqual(data.installments, preselectedInstallments)
    }

    func test_supportedCardLogos_whenFieldActiveOrInactive_shouldUpdateVisibility() throws {

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration()
        )

        setupRootViewController(sut.viewController)
        
        let numberItem = sut.cardViewController.items.numberContainerItem.numberItem
        
        let cardNumberItemView: FormCardNumberItemView = try XCTUnwrap(sut.viewController.view.findView(with: "AdyenCard.FormCardNumberContainerItem.numberItem"))
        let logoItemView: FormCardLogosItemView = try XCTUnwrap(sut.viewController.view.findView(with: "AdyenCard.CardComponent.numberContainerItem.supportedCardLogosItem"))

        XCTAssertFalse(logoItemView.isHidden)

        // valid card but still active. logos should be hidden
        numberItem.isActive = true
        try populate(textItemView: cardNumberItemView, with: XCTUnwrap(Dummy.visaCard.number))
        wait(until: logoItemView, at: \.isHidden, is: true)

        // with valid card and inactive, logos should still be hidden
        numberItem.isActive = false
        wait(for: .aMoment)
        XCTAssertTrue(logoItemView.isHidden)

        // invalid card and active/inactive numberitem, logos should be visible
        numberItem.isActive = true
        populate(textItemView: cardNumberItemView, with: "1234")
        wait(until: logoItemView, at: \.isHidden, is: false)
        
        numberItem.isActive = false
        wait(for: .aMoment) // Logo item view should still be hidden after waiting a bit
        XCTAssertFalse(logoItemView.isHidden)
    }

    func test_brandDisplayMode_withSelectableCoBadgedBrands_shouldBeDualSelectable() {
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration()
        )

        sut.viewController.loadViewIfNeeded()

        let response = BinLookupResponse(
            brands: [DetectedCardBrand(brand: .visa), DetectedCardBrand(brand: .carteBancaire)],
            issuingCountryCode: "FR",
            isCreatedLocally: false
        )

        sut.cardViewController.handleBinLookupResponse(response)

        XCTAssertEqual(sut.cardViewController.items.numberContainerItem.numberItem.brandDisplayMode, .dualSelectable)
    }

    func test_brandDisplayMode_withUnselectableCoBadgedBrands_shouldBeDualUnselectable() {
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration()
        )

        sut.viewController.loadViewIfNeeded()

        let response = BinLookupResponse(
            brands: [DetectedCardBrand(brand: .masterCard), DetectedCardBrand(brand: .other(named: "eftpos_australia"))],
            issuingCountryCode: "AU",
            isCreatedLocally: false
        )

        sut.cardViewController.handleBinLookupResponse(response)

        XCTAssertEqual(sut.cardViewController.items.numberContainerItem.numberItem.brandDisplayMode, .dualUnselectable)
    }

    func test_brandDisplayMode_whenSubsequentBinLookupReturnsSingleBrand_shouldResetToSingle() {
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration()
        )

        sut.viewController.loadViewIfNeeded()

        let dualBrandResponse = BinLookupResponse(
            brands: [DetectedCardBrand(brand: .visa), DetectedCardBrand(brand: .carteBancaire)],
            issuingCountryCode: "FR",
            isCreatedLocally: false
        )
        sut.cardViewController.handleBinLookupResponse(dualBrandResponse)

        let singleBrandResponse = BinLookupResponse(
            brands: [DetectedCardBrand(brand: .visa)],
            issuingCountryCode: "FR",
            isCreatedLocally: false
        )
        sut.cardViewController.handleBinLookupResponse(singleBrandResponse)

        XCTAssertEqual(sut.cardViewController.items.numberContainerItem.numberItem.brandDisplayMode, .single)
    }

    func test_dualBrandAnalytics_whenSelectableBrandsAppear_shouldSendDisplayedEvent() {
        let analyticsProviderMock = AnalyticsProviderMock()
        let context = AdyenContext(
            apiContext: Dummy.apiContext,
            amount: Dummy.amount,
            publicKey: Dummy.publicKey,
            browserInfo: nil,
            analyticsProvider: analyticsProviderMock
        )
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration()
        )

        sut.viewController.loadViewIfNeeded()

        let response = BinLookupResponse(
            brands: [DetectedCardBrand(brand: .visa), DetectedCardBrand(brand: .carteBancaire)],
            issuingCountryCode: "FR",
            isCreatedLocally: false
        )

        sut.cardViewController.handleBinLookupResponse(response)

        let dualBrandDisplayedCalled = analyticsProviderMock.infos.filter { $0.type == .displayed }.first
        XCTAssertNotNil(dualBrandDisplayedCalled)
        XCTAssertEqual(dualBrandDisplayedCalled?.target, .dualBrandButton)
        XCTAssertNotNil(dualBrandDisplayedCalled?.configData)
        XCTAssertNotNil(dualBrandDisplayedCalled?.brand)
    }

    func test_dualBrandAnalytics_whenUserSelectsBrand_shouldSendSelectedEvent() {
        let analyticsProviderMock = AnalyticsProviderMock()
        let context = AdyenContext(
            apiContext: Dummy.apiContext,
            amount: Dummy.amount,
            publicKey: Dummy.publicKey,
            browserInfo: nil,
            analyticsProvider: analyticsProviderMock
        )
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration()
        )

        setupRootViewController(sut.viewController)

        let response = BinLookupResponse(
            brands: [DetectedCardBrand(brand: .visa), DetectedCardBrand(brand: .carteBancaire)],
            issuingCountryCode: "FR",
            isCreatedLocally: false
        )
        sut.cardViewController.handleBinLookupResponse(response)

        sut.cardViewController.items.numberContainerItem.numberItem.selectBrand(from: .primary)

        wait(for: .aMoment)

        XCTAssertEqual(analyticsProviderMock.initialEventCallsCount, 1)
        let dualBrandSelectedCalled = analyticsProviderMock.infos.filter { $0.type == .selected }.first
        XCTAssertNotNil(dualBrandSelectedCalled)
        XCTAssertEqual(dualBrandSelectedCalled?.brand, response.brands?.first?.brand.rawValue)
        XCTAssertEqual(dualBrandSelectedCalled?.target, .dualBrandButton)
        XCTAssertNil(dualBrandSelectedCalled?.configData)
    }

    func test_storePaymentMethodField_shouldUpdateVisibilityBasedOnBinResponse() {
        
        // Given
        
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration()
        )

        let cardViewController = sut.cardViewController
        
        // Field should be visible and disabled by default
        
        XCTAssertFalse(cardViewController.items.storeDetailsItem.value)
        XCTAssertTrue(cardViewController.items.storeDetailsItem.isVisible)
        
        // Enable storing when field visible
        
        sut.update(storePaymentMethodFieldValue: true)
        XCTAssertTrue(cardViewController.items.storeDetailsItem.value)
        
        // Hiding field should disable storing
        
        sut.update(storePaymentMethodFieldVisibility: false)
        XCTAssertFalse(cardViewController.items.storeDetailsItem.isVisible)
        XCTAssertFalse(cardViewController.items.storeDetailsItem.value)
        
        // Enabling storing while field is hidden should be ignored
        
        sut.update(storePaymentMethodFieldValue: true)
        XCTAssertFalse(cardViewController.items.storeDetailsItem.isVisible)
        XCTAssertFalse(cardViewController.items.storeDetailsItem.value)
    }
    
    func test_prefilling_withShopperInformation_shouldPrefillCardholderNameAndSocialSecurityNumber() throws {
        // Given
        var configuration = CardConfiguration()
        configuration.showCardholderName = true
        configuration.shopperInformation = shopperInformation

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )

        // When
        setupRootViewController(sut.cardViewController)

        // Then
        let view: UIView = sut.cardViewController.view

        let holdernameView: FormTextInputItemView = try XCTUnwrap(view.findView(by: CardViewIdentifier.holdername))
        let expectedHoldername = try XCTUnwrap(shopperInformation.card?.holderName)
        XCTAssertEqual(expectedHoldername, holdernameView.item.value)

        let socialSecurityNumberView: FormTextInputItemView = try XCTUnwrap(view.findView(by: CardViewIdentifier.socialSecurityNumber))
        let expectedSocialSecurityNumber = try XCTUnwrap(shopperInformation.socialSecurityNumber)
        XCTAssertEqual(expectedSocialSecurityNumber, socialSecurityNumberView.item.value)
    }

    func test_prefilling_withNoShopperInformation_shouldNotPrefillCardholderNameOrSocialSecurityNumber() throws {
        // Given
        var configuration = CardConfiguration()
        configuration.showCardholderName = true
        configuration.billingAddressMode = .full(supportedCountryCodes: [], hideForCardBrands: [])

        let sut = CardComponent(
            paymentMethod: method,
            context: Dummy.context(with: nil),
            configuration: configuration
        )

        // When
        setupRootViewController(sut.cardViewController)

        // Then
        let view: UIView = sut.cardViewController.view

        let holdernameView: FormTextInputItemView = try XCTUnwrap(view.findView(by: CardViewIdentifier.holdername))
        let holdername = holdernameView.item.value
        XCTAssertTrue(holdername.isEmpty)

        let socialSecurityNumberView: FormTextInputItemView = try XCTUnwrap(view.findView(by: CardViewIdentifier.socialSecurityNumber))
        let socialSecurityNumber = socialSecurityNumberView.item.value
        XCTAssertTrue(socialSecurityNumber.isEmpty)
    }

    func test_holderNameField_withEmptyValue_shouldBeInvalid() {
        var configuration = CardConfiguration()
        configuration.showCardholderName = true
        configuration.localizationParameters = LocalizationParameters(tableName: "AdyenUIHost", keySeparator: nil)

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )

        let items = sut.cardViewController.items
        XCTAssertFalse(items.holderNameItem.isValid())
    }

    func test_payButton_withLocaleParameter_shouldFormatAmountCorrectly() {
        let amount = Amount(value: 1234567, currencyCode: "USD")
        let context = AdyenContext(
            apiContext: Dummy.apiContext,
            amount: amount,
            publicKey: Dummy.publicKey,
            browserInfo: nil,
            analyticsProvider: AnalyticsProviderMock()
        )

        // When
        var configuration = CardConfiguration()
        configuration.localizationParameters = LocalizationParameters(locale: "ko-KR")
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )

        // Then
        let items = sut.cardViewController.items
        XCTAssertEqual(items.button.title, "Pay US$12,345.67")
    }

    func test_payButton_withEnforcedLocale_shouldUseEnforcedLocaleFormatting() {
        let amount = Amount(value: 1234567, currencyCode: "USD")
        let context = AdyenContext(
            apiContext: Dummy.apiContext,
            amount: amount,
            publicKey: Dummy.publicKey,
            browserInfo: nil,
            analyticsProvider: AnalyticsProviderMock()
        )

        // When
        var configuration = CardConfiguration()
        configuration.localizationParameters = LocalizationParameters(enforcedLocale: "ru-RU")
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )

        // Then
        let items = sut.cardViewController.items
        XCTAssertEqual(items.button.title, "Заплатить 12 345,67 $")
    }

    func test_holderNameField_withMinimumLength_shouldBeValid() {
        var configuration = CardConfiguration()
        configuration.showCardholderName = true
        configuration.localizationParameters = LocalizationParameters(tableName: "AdyenUIHost", keySeparator: nil)

        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: configuration
        )

        let items = sut.cardViewController.items
        items.holderNameItem.value = "A"
        XCTAssertTrue(items.holderNameItem.isValid())
    }

    func test_submit_withCardholderNameShown_shouldSendHolderName() throws {
        // Given
        let configuration = CardConfiguration().showCardholderName(true)
        let sut = makeSUT(configuration: configuration)
        let delegate = PaymentComponentDelegateMock()
        sut.delegate = delegate
        setupRootViewController(sut.viewController)
        let view: UIView = sut.viewController.view

        // When
        fillCard(on: view, with: Dummy.visaCard)
        let holderNameView: FormTextInputItemView = try XCTUnwrap(view.findView(by: CardViewIdentifier.holdername))
        populate(textItemView: holderNameView, with: "Katrina del Mar")
        tapSubmitButton(on: view)

        // Then
        XCTAssertEqual(delegate.didSubmitCallsCount, 1)
        let details = try XCTUnwrap(delegate.didSubmitReceivedArguments?.data.paymentMethod as? CardDetails)
        XCTAssertEqual(details.holderName, "Katrina del Mar")
    }

    func test_submit_withCardholderNameHidden_shouldNotSendHolderName() throws {
        // Given
        let configuration = CardConfiguration().showCardholderName(false)
        let sut = makeSUT(configuration: configuration)
        let delegate = PaymentComponentDelegateMock()
        sut.delegate = delegate
        setupRootViewController(sut.viewController)
        let view: UIView = sut.viewController.view
        sut.cardViewController.items.holderNameItem.value = "Katrina del Mar"

        // When
        fillCard(on: view, with: Dummy.visaCard)
        tapSubmitButton(on: view)

        // Then
        XCTAssertEqual(delegate.didSubmitCallsCount, 1)
        let details = try XCTUnwrap(delegate.didSubmitReceivedArguments?.data.paymentMethod as? CardDetails)
        XCTAssertNil(details.holderName)
    }

    func test_expiryDateField_whenValueEntered_shouldParseMonthAndYear() {
        let sut = CardComponent(
            paymentMethod: method,
            context: context,
            configuration: CardConfiguration()
        )
        
        let expiryDateItem = sut.cardViewController.items.expiryDateItem
        
        XCTAssertNil(expiryDateItem.expiryMonth)
        XCTAssertNil(expiryDateItem.expiryYear)
        
        fillCard(on: sut.viewController.view, with: Dummy.visaCard)
        
        wait(until: expiryDateItem, at: \.expiryYear, is: "2030")
        wait(until: expiryDateItem, at: \.expiryMonth, is: "03")
    }

    // MARK: - Private

    private func focus(textItemView: some FormTextItemView<some FormTextItem>) {
        textItemView.textField.becomeFirstResponder()
        wait(until: textItemView.textField, at: \.isFirstResponder, is: true)
    }

    private enum CardViewIdentifier {
        static let holdername = "AdyenCard.CardComponent.holderNameItem"
        static let billingAddress = "AdyenCard.CardComponent.billingAddress"
        static let zipCode = "AdyenCard.CardComponent.postalCodeItem"
        static let fullAddressZipCode = "AdyenCard.CardComponent.billingAddress.postalCode"
        static let city = "AdyenCard.CardComponent.billingAddress.city"
        static let houseNumberOrName = "AdyenCard.CardComponent.billingAddress.houseNumberOrName"
        static let street = "AdyenCard.CardComponent.billingAddress.street"
        static let stateOrProvince = "AdyenCard.CardComponent.billingAddress.stateOrProvince"
        static let socialSecurityNumber = "AdyenCard.CardComponent.socialSecurityNumberItem"
        static let securityCode = "AdyenCard.CardComponent.securityCodeItem"
        static let expiryDate = "AdyenCard.CardComponent.expiryDateItem"
        static let cardNumber = "AdyenCard.FormCardNumberContainerItem.numberItem"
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
            socialSecurityNumber: "78542134370",
            card: .init(holderName: "Katrina del Mar")
        )
    }
}

extension UIView {

    func printForTesting(indent: String) {
        print("\(indent) \(self.accessibilityIdentifier ?? "\(String(describing: type(of: self)))")")
        for view in self.subviews {
            print(view.printForTesting(indent: indent + " -"))
        }
    }
}

extension CardComponentTests {

    private func assertCardSubmission(
        amount: Amount,
        showsStorePaymentMethod: Bool,
        expectsConsentField: Bool,
        shopperSelectsStorePaymentMethod: Bool = false,
        expectedStorePaymentMethod: Bool?,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws {
        let configuration = CardConfiguration().showStorePaymentMethod(showsStorePaymentMethod)
        let sut = makeSUT(configuration: configuration, amount: amount)
        let delegate = PaymentComponentDelegateMock()
        sut.delegate = delegate
        setupRootViewController(sut.viewController)

        let view = try XCTUnwrap(sut.viewController.view, file: file, line: line)
        let consentField: FormToggleItemView? = view.findView(with: "AdyenCard.CardComponent.storeDetailsItem")
        XCTAssertEqual(consentField != nil, expectsConsentField, file: file, line: line)
        if shopperSelectsStorePaymentMethod {
            consentField?.accessibilityActivate()
        }

        fillCard(on: view, with: Dummy.visaCard)
        tapSubmitButton(on: view)

        XCTAssertEqual(delegate.didSubmitCallsCount, 1, file: file, line: line)
        let data = try XCTUnwrap(delegate.didSubmitReceivedArguments?.data, file: file, line: line)
        XCTAssertEqual(data.storePaymentMethod, expectedStorePaymentMethod, file: file, line: line)
    }

    private func makeSUT(
        configuration: CardConfiguration,
        amount: Amount? = nil,
        addressCallbacks: AddressCallbacks? = nil
    ) -> CardComponent {
        var callbacks = CardCallbacks()
        callbacks.addressCallbacks = addressCallbacks
        return CardComponent(
            paymentMethod: method,
            context: Dummy.context(with: amount),
            configuration: configuration,
            binProvider: BinInfoProviderMock(),
            callbacks: callbacks
        )
    }

    private func makeSUT(installmentConfiguration: InstallmentConfiguration) -> CardComponent {
        var configuration = CardConfiguration()
        configuration.installmentConfiguration = installmentConfiguration
        return makeSUT(configuration: configuration)
    }

    func fillCard(on view: UIView, with card: CheckoutCard) {
        let cardNumberItemView: FormTextItemView<FormCardNumberItem>? = view.findView(with: "AdyenCard.FormCardNumberContainerItem.numberItem")
        let expiryDateItemView: FormTextInputItemView? = view.findView(with: "AdyenCard.CardComponent.expiryDateItem")
        let securityCodeItemView: FormTextItemView<FormCardSecurityCodeItem>? = view.findView(with: "AdyenCard.CardComponent.securityCodeItem")

        populate(textItemView: cardNumberItemView!, with: card.number ?? "")
        populate(textItemView: expiryDateItemView!, with: "\(card.expiryMonth ?? "") \(card.expiryYear ?? "")")
        populate(textItemView: securityCodeItemView!, with: card.securityCode ?? "")
    }

    func triggerEditing(on itemView: FormTextInputItemView, isEditing: Bool) {
        if isEditing {
            itemView.textField.delegate?.textFieldDidBeginEditing?(itemView.textField)
        } else {
            itemView.textField.delegate?.textFieldDidEndEditing?(itemView.textField)
        }
    }

    func setInterfaceStyle(_ style: UIUserInterfaceStyle) {
        UIApplication.shared.adyen.mainKeyWindow?.overrideUserInterfaceStyle = style
        wait(for: .aMoment)
    }

    func dynamicColor(light: UIColor, dark: UIColor) -> UIColor {
        UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark ? dark : light
        }
    }

    func resolvedBorderColor(for color: UIColor, interfaceStyle: UIUserInterfaceStyle) -> CGColor {
        color.resolvedColor(with: UITraitCollection(userInterfaceStyle: interfaceStyle)).cgColor
    }

    func tapSubmitButton(on view: UIView) {
        let payButtonItemViewButton: UIControl? = view.findView(with: "AdyenCard.CardComponent.payButtonItem.button")
        payButtonItemViewButton?.sendActions(for: .touchUpInside)
    }
}

extension NSAttributedString {

    var foregroundColor: UIColor? {
        var range = NSRange(location: 0, length: string.count)
        return attribute(NSAttributedString.Key.foregroundColor, at: 0, effectiveRange: &range) as? UIColor
    }

    var font: UIFont? {
        var range = NSRange(location: 0, length: string.count)
        return attribute(NSAttributedString.Key.font, at: 0, effectiveRange: &range) as? UIFont
    }
}

// MARK: - CheckoutLocalizationProvider wiring (Phase 3)

extension CardComponentTests {

    func test_cardComponent_withProviderOverride_shouldRenderCustomCardNumberTitle() {
        var configuration = CardConfiguration()
        configuration.localizationProvider = CardLocalizationProviderMock(values: [.cardNumber: "Custom number"])

        let sut = CardComponent(paymentMethod: method, context: context, configuration: configuration)

        XCTAssertEqual(sut.cardViewController.items.numberContainerItem.numberItem.title, "Custom number")
    }

    func test_cardComponent_withProviderOverride_shouldRenderCustomSecurityCodeTitle() {
        var configuration = CardConfiguration()
        configuration.localizationProvider = CardLocalizationProviderMock(values: [.cardSecurityCode: "Custom security code"])

        let sut = CardComponent(paymentMethod: method, context: context, configuration: configuration)

        XCTAssertEqual(sut.cardViewController.items.securityCodeItem.title, "Custom security code")
    }

    func test_cardComponent_withProviderOverride_shouldRenderCustomStorePaymentMethodTitle() {
        var configuration = CardConfiguration()
        configuration.localizationProvider = CardLocalizationProviderMock(values: [.cardStoreDetailsLabel: "Remember this card"])

        let sut = CardComponent(paymentMethod: method, context: context, configuration: configuration)

        XCTAssertEqual(sut.cardViewController.items.storeDetailsItem.title, "Remember this card")
    }

    func test_validationMessages_withEnglishLocale_shouldAskForValidCardNumberAndExpiryDate() {
        var configuration = CardConfiguration()
        configuration.localizationParameters = LocalizationParameters(enforcedLocale: "en-US")

        let sut = CardComponent(paymentMethod: method, context: context, configuration: configuration)

        let items = sut.cardViewController.items
        XCTAssertEqual(items.numberContainerItem.numberItem.validationFailureMessage, "Enter a valid card number")
        XCTAssertEqual(
            items.expiryDateItem.validationFailureMessage,
            "Enter a valid expiry date. Front of card in MM/YY format"
        )
    }

    func test_expiryDateItem_withEnglishLocale_shouldShowFrontOfCardHint() {
        var configuration = CardConfiguration()
        configuration.localizationParameters = LocalizationParameters(enforcedLocale: "en-US")

        let sut = CardComponent(paymentMethod: method, context: context, configuration: configuration)

        XCTAssertEqual(sut.cardViewController.items.expiryDateItem.placeholder, "Front of card in MM/YY format")
    }

    func test_storeDetailsItem_withEnglishLocale_shouldShowCardSpecificTitle() {
        var configuration = CardConfiguration()
        configuration.localizationParameters = LocalizationParameters(enforcedLocale: "en-US")

        let sut = CardComponent(paymentMethod: method, context: context, configuration: configuration)

        XCTAssertEqual(sut.cardViewController.items.storeDetailsItem.title, "Remember my card details for future payments")
    }

    func test_cardComponent_withProviderReturningNil_shouldFallbackToSDKLocalization() {
        var configuration = CardConfiguration()
        configuration.localizationProvider = CardLocalizationProviderMock(values: [:])

        let sut = CardComponent(paymentMethod: method, context: context, configuration: configuration)

        XCTAssertEqual(
            sut.cardViewController.items.numberContainerItem.numberItem.title,
            localizedString(.cardNumberItemTitle, nil)
        )
    }

    func test_cardComponent_withPartialOverride_shouldMixCustomAndFallbackStrings() {
        var configuration = CardConfiguration()
        configuration.localizationProvider = CardLocalizationProviderMock(values: [
            .cardNumber: "Card #"
        ])

        let sut = CardComponent(paymentMethod: method, context: context, configuration: configuration)
        let items = sut.cardViewController.items

        XCTAssertEqual(items.numberContainerItem.numberItem.title, "Card #")
        // Security code was not overridden — falls back to the SDK bundle.
        XCTAssertEqual(items.securityCodeItem.title, localizedString(.cardSecurityCodeLabel, nil))
    }

    func test_cardComponent_withProviderAndEnforcedLocale_shouldReceiveEnforcedLocale() {
        let provider = CardLocalizationProviderMock(values: [.cardNumber: "Numéro"])
        var configuration = CardConfiguration()
        configuration.localizationProvider = provider
        configuration.localizationParameters = LocalizationParameters(enforcedLocale: "fr-FR")

        let sut = CardComponent(paymentMethod: method, context: context, configuration: configuration)
        _ = sut.cardViewController.items.numberContainerItem.numberItem.title

        XCTAssertEqual(provider.lastLocale?.identifier, "fr-FR")
    }
}

private final class CardLocalizationProviderMock: CheckoutLocalizationProvider {

    private let values: [CheckoutLocalizationKey: String]
    private(set) var lastLocale: Locale?

    init(values: [CheckoutLocalizationKey: String]) {
        self.values = values
    }

    func localizedString(_ key: CheckoutLocalizationKey, locale: Locale) -> String? {
        lastLocale = locale
        return values[key]
    }
}
