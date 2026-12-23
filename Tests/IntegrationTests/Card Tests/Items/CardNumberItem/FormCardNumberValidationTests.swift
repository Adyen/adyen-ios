//
// Copyright (c) 2025 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenCard
@_spi(AdyenInternal) @testable import AdyenUI
import XCTest

/// Tests for card number validation display behavior.
/// See FORM_VALIDATION_SPECS.md for use case definitions (UC5-UC9, UC13).
class FormCardNumberValidationTests: XCTestCase {

    static let testURL = URL(string: "https://example.com")!

    override func run() {
        AdyenDependencyValues.runTestWithValues {
            $0.imageLoader = ImageLoaderMock()
        } perform: {
            super.run()
        }
    }

    // MARK: - UC5: Card Number - Brand Detection Hides Placeholder (No Error)

    /// UC5: GIVEN an empty card number field with brand logos placeholder
    /// WHEN the user types "4" (Visa prefix)
    /// THEN the Visa brand icon should appear in accessory
    /// AND NO validation error should be shown (brand detection is NOT a validation trigger)
    func testUC5_BrandDetection_NoErrorShown() {
        // Given
        let item = FormCardNumberItem(cardBrandLogos: [
            .init(url: Self.testURL, brand: .visa),
            .init(url: Self.testURL, brand: .masterCard)
        ])
        let sut = FormCardNumberItemView(item: item)

        // Simulate user starting to type
        sut.textField.delegate?.textFieldDidBeginEditing?(sut.textField)

        // When - user types "4" (Visa prefix)
        sut.textField.text = "4"
        _ = sut.textField(
            sut.textField, shouldChangeCharactersIn: NSRange(location: 0, length: 0),
            replacementString: "4"
        )

        // Then - NO error should be shown (brand detection is not validation)
        XCTAssertTrue(
            sut.footerLabel.isHidden,
            "No error should be shown - brand detection is NOT a validation trigger"
        )
        XCTAssertFalse(item.validationState.shouldShowError, "shouldShowValidationError should be false")

        // The accessory should show brand, not validation error
        if case .invalid = sut.accessory {
            XCTFail("Should not show invalid accessory - should show brand icon instead")
        }
    }

    /// UC5: Test that brand logos placeholder disappears when brand is detected
    func testUC5_BrandDetection_PlaceholderDisappears() {
        // Given
        let containerItem = FormCardNumberContainerItem(
            cardBrandLogos: [
                .init(url: Self.testURL, brand: .visa),
                .init(url: Self.testURL, brand: .masterCard)
            ],
            showSupportedCardBrandLogos: true,
            style: FormTextItemStyle(),
            localizationParameters: nil,
            scanCardHandler: nil
        )

        // Initially logos should be visible (placeholder)
        XCTAssertFalse(
            containerItem.supportedCardLogosItem.isHidden.wrappedValue,
            "Brand logos should be visible initially as placeholder"
        )

        // When - brand is detected (simulating typing "4")
        containerItem.update(brands: [DetectedCardBrand(brand: .visa)])

        // Then - logos should be hidden (brand is known, placeholder not needed)
        XCTAssertTrue(
            containerItem.supportedCardLogosItem.isHidden.wrappedValue,
            "Brand logos placeholder should disappear when brand is detected"
        )

        // AND - no error should be shown on the number item
        XCTAssertFalse(
            containerItem.numberItem.validationState.shouldShowError,
            "No validation error should be shown - brand detection is not validation"
        )
    }

    // MARK: - UC6: Card Number - Error Keeps Logos Hidden When Brand Detected

    /// UC6: GIVEN a card number field with supported brand logos below
    /// AND the field contains an invalid card number with a detected brand
    /// WHEN the user taps on another field (focus loss)
    /// THEN the validation error message should appear AND brand logos should remain hidden
    func test_supportedCardLogos_whenErrorShowsWithDetectedBrand_shouldStayHidden() {
        // Given
        let containerItem = makeContainerItemWithLogos()

        let numberItem = containerItem.numberItem
        let logosItem = containerItem.supportedCardLogosItem
        let sut = FormCardNumberItemView(item: numberItem)

        // Simulate entering invalid card number with a detected brand and losing focus
        sut.textField.delegate?.textFieldDidBeginEditing?(sut.textField)
        sut.textField.text = "4111"
        numberItem.value = "4111"
        containerItem.update(brands: [DetectedCardBrand(brand: .visa)])

        // When - focus loss triggers validation
        sut.textField.delegate?.textFieldDidEndEditing?(sut.textField)

        // Then - wait for animation and verify error is shown
        wait(until: { !sut.footerLabel.isHidden }, timeout: 1.0)
        XCTAssertTrue(
            numberItem.validationState.shouldShowError,
            "Error should be shown after focus loss with invalid input"
        )
        XCTAssertFalse(sut.footerLabel.isHidden, "Footer should show error message")
        XCTAssertTrue(
            logosItem.isHidden.wrappedValue,
            "Brand logos should remain hidden while a brand is detected"
        )
    }

    // MARK: - UC7: Card Number - Re-entering Field Keeps Logos Visible

    /// UC7: GIVEN a card number field showing a validation error
    /// AND no brand has been detected
    /// WHEN the user taps back into the card number field
    /// THEN the validation error should clear AND brand logos should stay visible
    func test_supportedCardLogos_whenFieldWithErrorIsReentered_shouldStayVisible() {
        // Given - set up error state first
        let containerItem = makeContainerItemWithLogos()

        let numberItem = containerItem.numberItem
        let logosItem = containerItem.supportedCardLogosItem
        let sut = FormCardNumberItemView(item: numberItem)

        // Set up error state
        sut.textField.delegate?.textFieldDidBeginEditing?(sut.textField)
        sut.textField.text = "1234"
        numberItem.value = "1234"
        sut.textField.delegate?.textFieldDidEndEditing?(sut.textField)

        // Verify error state
        XCTAssertTrue(numberItem.validationState.shouldShowError, "Precondition: error should be shown")
        XCTAssertFalse(logosItem.isHidden.wrappedValue, "Brand logos should stay visible while the error is shown")

        // When - user taps back into field
        sut.textField.delegate?.textFieldDidBeginEditing?(sut.textField)

        // Then - error should clear
        XCTAssertFalse(
            numberItem.validationState.shouldShowError, "Error should clear when field gains focus"
        )
        wait(until: { sut.footerLabel.isHidden }, timeout: 1.0)
        XCTAssertFalse(logosItem.isHidden.wrappedValue, "Brand logos should stay visible after the error clears")
    }

    // MARK: - UC8: Card Number - Valid Input Hides Logos

    /// UC8: GIVEN a card number field with a complete, valid card number
    /// WHEN validation completes
    /// THEN the supported brand logos should be hidden (valid state)
    /// AND the valid checkmark accessory should appear
    func testUC8_ValidInputHidesLogos() {
        // Given
        let item = FormCardNumberItem(cardBrandLogos: [
            .init(url: Self.testURL, brand: .visa),
            .init(url: Self.testURL, brand: .masterCard)
        ])
        item.validator = CardNumberValidator(
            isLuhnCheckEnabled: true, isEnteredBrandSupported: true
        )

        let sut = FormCardNumberItemView(item: item)

        // Simulate entering valid Visa card
        sut.textField.delegate?.textFieldDidBeginEditing?(sut.textField)
        let validVisaNumber = "4111111111111111"
        sut.textField.text = validVisaNumber
        item.value = validVisaNumber

        // When - focus loss
        sut.textField.delegate?.textFieldDidEndEditing?(sut.textField)

        // Then - should show valid state
        XCTAssertFalse(item.validationState.shouldShowError, "No error for valid input")

        // Card number uses customView for valid state to show detected brand
        if case .customView = sut.accessory {
            // Expected - card number shows brand icon when valid
        } else if case .valid = sut.accessory {
            // Also acceptable
        } else {
            XCTFail("Should show valid state accessory, got: \(sut.accessory)")
        }
    }

    // MARK: - UC9: Card Number - Partial Input While Typing (No Validation)

    /// UC9: GIVEN a card number field with partial input
    /// AND the user is actively typing (field has focus)
    /// WHEN the value changes
    /// THEN NO validation should occur AND NO error should appear
    func testUC9_PartialInputWhileTyping_NoValidation() {
        // Given
        let item = FormCardNumberItem(cardBrandLogos: [
            .init(url: Self.testURL, brand: .visa),
            .init(url: Self.testURL, brand: .masterCard)
        ])
        let sut = FormCardNumberItemView(item: item)

        // Simulate user typing
        sut.textField.delegate?.textFieldDidBeginEditing?(sut.textField)

        // When - user types partial input "4111"
        for char in "4111" {
            let currentText = sut.textField.text ?? ""
            sut.textField.text = currentText + String(char)
            item.value = sut.textField.text ?? ""
            _ = sut.textField(
                sut.textField,
                shouldChangeCharactersIn: NSRange(location: currentText.count, length: 0),
                replacementString: String(char)
            )
        }

        // Then - no validation error while typing
        XCTAssertFalse(item.validationState.shouldShowError, "No validation error while typing")
        XCTAssertTrue(sut.footerLabel.isHidden, "Footer should be hidden while typing")

        // Accessory should not show invalid state
        if case .invalid = sut.accessory {
            XCTFail("Should not show invalid accessory while user is typing")
        }
    }

    // MARK: - UC13: Animation - Footer Transitions

    /// UC13: Test that footer label uses animation for transitions
    /// Note: This is a behavior documentation test - actual animation timing is hard to test
    func testUC13_FooterTransitionAnimation_ErrorAppears() {
        // Given
        let item = FormCardNumberItem(cardBrandLogos: [
            .init(url: Self.testURL, brand: .visa)
        ])
        let sut = FormCardNumberItemView(item: item)

        // Simulate entering invalid input and losing focus
        sut.textField.delegate?.textFieldDidBeginEditing?(sut.textField)
        sut.textField.text = "1234"
        item.value = "1234"

        // When - validation triggered
        sut.textField.delegate?.textFieldDidEndEditing?(sut.textField)

        // Then - wait for animation and verify footer appears
        wait(until: { !sut.footerLabel.isHidden }, timeout: 1.0)
        XCTAssertFalse(sut.footerLabel.isHidden, "Footer should appear (with animation)")
    }

    // MARK: - Integration: Container Coordination

    /// Test that FormCardNumberContainerItem properly coordinates visibility
    func testContainerCoordinatesBrandLogosVisibility() {
        // Given
        let containerItem = FormCardNumberContainerItem(
            cardBrandLogos: [
                .init(url: Self.testURL, brand: .visa),
                .init(url: Self.testURL, brand: .masterCard)
            ],
            showSupportedCardBrandLogos: true,
            style: FormTextItemStyle(),
            localizationParameters: nil,
            scanCardHandler: nil
        )

        // Verify initial state
        XCTAssertFalse(
            containerItem.supportedCardLogosItem.isHidden.wrappedValue,
            "Brand logos should be visible initially"
        )

        // When brands are detected (valid brand)
        containerItem.update(brands: [DetectedCardBrand(brand: .visa)])

        // Then logos should be hidden (brand detected)
        XCTAssertTrue(
            containerItem.supportedCardLogosItem.isHidden.wrappedValue,
            "Brand logos should be hidden when valid brand is detected"
        )
    }

    /// Test that an error on an empty field keeps the supported brand logos visible
    func test_supportedCardLogos_whenEmptyFieldShowsError_shouldStayVisible() {
        // Given
        let containerItem = makeContainerItemWithLogos()
        let numberItem = containerItem.numberItem
        let sut = FormCardNumberItemView(item: numberItem)

        // When - explicit validation (e.g. Pay button) with an empty field
        sut.showValidation()

        // Then
        XCTAssertTrue(numberItem.validationState.shouldShowError, "Precondition: error should be shown")
        XCTAssertFalse(
            containerItem.supportedCardLogosItem.isHidden.wrappedValue,
            "Brand logos should stay visible below the error"
        )
    }

    /// Test that an unsupported brand keeps the supported brand logos visible
    func test_supportedCardLogos_whenUnsupportedBrandIsDetected_shouldStayVisible() {
        // Given
        let containerItem = makeContainerItemWithLogos()

        // When
        containerItem.update(brands: [DetectedCardBrand(brand: .americanExpress, isSupported: false)])

        // Then
        XCTAssertFalse(
            containerItem.supportedCardLogosItem.isHidden.wrappedValue,
            "Brand logos should stay visible when the detected brand is not supported"
        )
    }

    private func makeContainerItemWithLogos() -> FormCardNumberContainerItem {
        FormCardNumberContainerItem(
            cardBrandLogos: [
                .init(url: Self.testURL, brand: .visa),
                .init(url: Self.testURL, brand: .masterCard)
            ],
            showSupportedCardBrandLogos: true,
            style: FormTextItemStyle(),
            localizationParameters: nil,
            scanCardHandler: nil
        )
    }
}
