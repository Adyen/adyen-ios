//
// Copyright (c) 2020 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenCard
@_spi(AdyenInternal) @testable import AdyenUI
import XCTest

class FormCardNumberItemViewTests: XCTestCase {
    
    var scanButtonTapped = false
    
    override func run() {
        AdyenDependencyValues.runTestWithValues {
            $0.imageLoader = ImageLoaderMock()
        } perform: {
            super.run()
        }
    }
    
    func test_accessory_whenEditingEndsWithEmptyValue_shouldShowCustomView() {
        let sut = setupSut()
        sut.isEditing = true
        sut.textField.delegate?.textFieldDidEndEditing?(sut.textField)
        
        if case .customView = sut.accessory {} else {
            XCTFail()
        }
    }
    
    func test_accessory_whenEditingEndsWithInvalidValue_shouldShowInvalid() {
        let validator = ValidatorMock()
        
        let validationExpectation = XCTestExpectation(description: "Expect validator.isValid() to be called.")
        validator.handleIsValid = { _ in
            validationExpectation.fulfill()
            return false
        }
        
        let sut = setupSut(validator: validator)
        sut.isEditing = true
        sut.item.value = "123456"
        sut.textField.text = "123456"
        sut.textField.delegate?.textFieldDidEndEditing?(sut.textField)
        
        wait(for: [validationExpectation], timeout: 10)
        XCTAssertEqual(sut.accessory, .invalid)
    }
    
    func test_accessory_whenEditingEndsWithValidValue_shouldShowCustomView() {
        let validator = ValidatorMock()
        
        let validationExpectation = XCTestExpectation(description: "Expect validator.isValid() to be called.")
        validator.handleIsValid = { _ in
            validationExpectation.fulfill()
            return true
        }
        
        let sut = setupSut(validator: validator)
        sut.isEditing = true
        sut.textField.text = "5454545454545454"
        sut.item.value = "5454545454545454"
        sut.textField.delegate?.textFieldDidEndEditing?(sut.textField)
        
        wait(for: [validationExpectation], timeout: 10)
        if case .customView = sut.accessory {} else {
            XCTFail()
        }
    }

    func test_textField_withNonAllowedCharacters_shouldSanitizeAndFormatInput() {
        // Given
        let cardNumberFormatter = CardNumberFormatter()
        let cardNumberValidator = CardNumberValidator(
            isLuhnCheckEnabled: true,
            isEnteredBrandSupported: true
        )
        
        let sut = setupSut(
            validator: cardNumberValidator,
            formatter: cardNumberFormatter
        )
        
        XCTAssertEqual(sut.textField.allowsEditingActions, false)

        // When
        sut.textField.text = ""
        _ = sut.textField(sut.textField, shouldChangeCharactersIn: .init(location: 0, length: 0), replacementString: "4111kdhr456")

        // Then
        let expectedItemValue = "4111456"
        XCTAssertEqual(expectedItemValue, sut.item.value)

        let expectedItemFormattedValue = "4111 456"
        XCTAssertEqual(expectedItemFormattedValue, sut.item.formattedValue)

        let expectedTextFieldText = sut.item.formattedValue
        XCTAssertEqual(expectedTextFieldText, sut.textField.text)
    }

    func test_textField_withValidCardNumber_shouldFormatInput() {
        // Given
        let cardNumberFormatter = CardNumberFormatter()
        let cardNumberValidator = CardNumberValidator(
            isLuhnCheckEnabled: true,
            isEnteredBrandSupported: true
        )
        
        let sut = setupSut(
            validator: cardNumberValidator,
            formatter: cardNumberFormatter
        )

        // When
        sut.textField.text = ""
        _ = sut.textField(sut.textField, shouldChangeCharactersIn: .init(location: 0, length: 0), replacementString: "5555341244441115")

        // Then
        let expectedItemValue = "5555341244441115"
        XCTAssertEqual(expectedItemValue, sut.item.value)

        let expectedItemFormattedValue = "5555 3412 4444 1115"
        XCTAssertEqual(expectedItemFormattedValue, sut.item.formattedValue)
        XCTAssertEqual(expectedItemFormattedValue, sut.textField.text)
    }
    
    func test_didReachMaximumLength_whenPastingNumberWithExactPanLength_shouldNotifyOnce() {
        
        let panLength = 5
        
        let cardNumberValidator = CardNumberValidator(
            isLuhnCheckEnabled: true,
            isEnteredBrandSupported: true,
            panLength: panLength
        )

        let sut = setupSut(validator: cardNumberValidator)
        
        let setup = makeExpectation_didReachMaximumLength_once(
            for: sut,
            panLength: panLength
        )
        
        // Testing pasting text that's exactly the panLength
        let cardNumberWithExactPanLength = (0..<panLength).reduce("") { $0 + "\($1)" }
        sut.textField.text = cardNumberWithExactPanLength
        sut.textDidChange(textField: sut.textField)
        
        wait(for: [setup.expectation], timeout: 0.1)
    }
    
    func test_didReachMaximumLength_whenTypingPastPanLength_shouldNotifyOnce() {
        
        let panLength = 5
        
        let cardNumberValidator = CardNumberValidator(
            isLuhnCheckEnabled: true,
            isEnteredBrandSupported: true,
            panLength: panLength
        )

        let sut = setupSut(validator: cardNumberValidator)
        
        let setup = makeExpectation_didReachMaximumLength_once(
            for: sut,
            panLength: panLength
        )
        
        // Testing "typing" text
        let cardNumberLongerThanPanLength = "5555341244"
        cardNumberLongerThanPanLength.forEach { character in
            sut.textField.text = sut.item.value + String(character)
            sut.textDidChange(textField: sut.textField)
        }
        
        wait(for: [setup.expectation], timeout: 0.1)
    }
    
    func test_didReachMaximumLength_whenDeletingFromLongerThanPanLength_shouldNotifyOnce() {
        
        let panLength = 5
        
        let cardNumberValidator = CardNumberValidator(
            isLuhnCheckEnabled: true,
            isEnteredBrandSupported: true,
            panLength: panLength
        )

        let sut = setupSut(validator: cardNumberValidator)
        
        let setup = makeExpectation_didReachMaximumLength_once(
            for: sut,
            panLength: panLength
        )
        
        // Testing "deleting" text character by character
        let cardNumberLongerThanPanLength = "5555341244"
        sut.item.value = cardNumberLongerThanPanLength
        cardNumberLongerThanPanLength.forEach { character in
            sut.textField.text = String(sut.item.value.prefix(max(0, sut.item.value.count - 1)))
            sut.textDidChange(textField: sut.textField)
        }
        
        wait(for: [setup.expectation], timeout: 0.1)
    }
    
    func test_didReachMaximumLength_whenPastingNumberLongerThanPanLength_shouldNotNotify() {
        
        let panLength = 5
        
        let cardNumberValidator = CardNumberValidator(
            isLuhnCheckEnabled: true,
            isEnteredBrandSupported: true,
            panLength: panLength
        )

        let sut = setupSut(validator: cardNumberValidator)
        
        let setup = makeExpectation_didReachMaximumLength_never(
            for: sut
        )
        
        // Testing pasting text that's longer than the panLength
        let cardNumberWithExactPanLength = (0..<(panLength + 2)).reduce("") { $0 + "\($1)" }
        sut.textField.text = cardNumberWithExactPanLength
        sut.textDidChange(textField: sut.textField)
        
        // We have to hold onto the setup as otherwise
        // the delegate would be released before the end of the test
        _ = setup
    }

    func test_makeCardScanAccessoryView_shouldReturnAccessoryViewWithScanButton() {

        // Given
        let panLength = 5
        let cardNumberValidator = CardNumberValidator(
            isLuhnCheckEnabled: true,
            isEnteredBrandSupported: true,
            panLength: panLength
        )

        let sut = setupSut(validator: cardNumberValidator)

        // When
        let cardScanAccessoryView = sut.makeCardScanAccessoryView(
            title: "Scan card",
            backgroundColor: .white,
            #selector(sut.scanButtonMockTapped)
        )

        // Then
        let scanButton = cardScanAccessoryView.subviews.last as? UIButton
        XCTAssertNotNil(scanButton, "The FormCardNumberItemView should contain a card scan button")
        
        XCTAssertFalse(scanButtonTapped)
        scanButton?.sendActions(for: .touchUpInside)
    }

    func test_makeCardScanAccessoryView_shouldOnlyUseSolidBackgroundBeforeiOS26() {
        let sut = setupSut()

        let cardScanAccessoryView = sut.makeCardScanAccessoryView(
            title: "Scan card",
            backgroundColor: .red,
            #selector(sut.scanButtonMockTapped)
        )

        let scanButton = cardScanAccessoryView.subviews.last as? UIButton
        XCTAssertNil(cardScanAccessoryView.backgroundColor)
        if #available(iOS 26.0, *) {
            XCTAssertNil(scanButton?.backgroundColor)
            XCTAssertNotNil(scanButton?.configuration)
        } else {
            XCTAssertEqual(scanButton?.backgroundColor, .red)
        }
    }

    func test_makeCardScanAccessoryView_fromiOS26_shouldStretchScanButtonAcrossAccessoryView() throws {
        guard #available(iOS 26.0, *) else {
            throw XCTSkip("The glass scan button is only used from iOS 26")
        }
        let sut = setupSut()

        let cardScanAccessoryView = sut.makeCardScanAccessoryView(
            title: "Scan card",
            backgroundColor: .red,
            #selector(sut.scanButtonMockTapped)
        )
        cardScanAccessoryView.widthAnchor.constraint(equalToConstant: 400).isActive = true
        cardScanAccessoryView.layoutIfNeeded()

        let scanButton = try XCTUnwrap(cardScanAccessoryView.subviews.last as? UIButton)
        XCTAssertEqual(scanButton.frame.minX, 16)
        XCTAssertEqual(scanButton.frame.width, 368)
    }

    func test_makeCardScanAccessoryView_fromiOS26_shouldBakeThemeTintIntoScanButtonImage() throws {
        guard #available(iOS 26.0, *) else {
            throw XCTSkip("The glass scan button is only used from iOS 26")
        }
        let highlight = UIColor(red: 0, green: 1, blue: 0, alpha: 1)
        let sut = setupSut(theme: CheckoutTheme(colors: CheckoutColors(highlight: highlight)))

        let cardScanAccessoryView = sut.makeCardScanAccessoryView(
            title: "Scan card",
            backgroundColor: .red,
            #selector(sut.scanButtonMockTapped)
        )

        let scanButton = try XCTUnwrap(cardScanAccessoryView.subviews.last as? UIButton)
        let image = try XCTUnwrap(scanButton.configuration?.image)
        XCTAssertEqual(image.renderingMode, .alwaysOriginal)
        try expectMostOpaquePixel(of: image, toBe: highlight)
        XCTAssertEqual(scanButton.configuration?.baseForegroundColor, highlight)
    }

    func test_makeCardScanAccessoryView_fromiOS26_withLargestTextSize_shouldKeepScanButtonTitleInsideButton() throws {
        guard #available(iOS 26.0, *) else {
            throw XCTSkip("The glass scan button is only used from iOS 26")
        }
        let sut = setupSut()
        let cardScanAccessoryView = sut.makeCardScanAccessoryView(
            title: "Scan your card with the camera",
            backgroundColor: .red,
            #selector(sut.scanButtonMockTapped)
        )
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 200))
        window.traitOverrides.preferredContentSizeCategory = .accessibilityExtraExtraExtraLarge
        window.addSubview(cardScanAccessoryView)
        window.isHidden = false

        cardScanAccessoryView.widthAnchor.constraint(equalToConstant: 400).isActive = true
        window.layoutIfNeeded()

        let scanButton = try XCTUnwrap(cardScanAccessoryView.subviews.last as? UIButton)
        let titleLabel = try XCTUnwrap(scanButton.titleLabel)
        XCTAssertTrue(
            scanButton.bounds.contains(titleLabel.frame),
            "The title \(titleLabel.frame) should stay inside the button \(scanButton.bounds)"
        )
    }

    func test_scanButton_beforeiOS26_afterEditingBegins_shouldKeepBackgroundThatFollowsAppearance() throws {
        if #available(iOS 26.0, *) {
            throw XCTSkip("The solid scan button is only used before iOS 26")
        }
        let item = FormCardNumberItem(cardBrandLogos: [], scanCardHandler: {})
        let sut = FormCardNumberItemView(item: item)

        sut.textField.delegate?.textFieldDidBeginEditing?(sut.textField)

        let scanButton = try XCTUnwrap(sut.textField.inputAccessoryView?.subviews.last as? UIButton)
        let background = try XCTUnwrap(scanButton.backgroundColor)
        let lightTraits = UITraitCollection(userInterfaceStyle: .light)
        let darkTraits = UITraitCollection(userInterfaceStyle: .dark)
        XCTAssertEqual(background.resolvedColor(with: lightTraits), sut.theme.colors.background.resolvedColor(with: lightTraits))
        XCTAssertEqual(background.resolvedColor(with: darkTraits), sut.theme.colors.background.resolvedColor(with: darkTraits))
    }
}

private extension FormCardNumberItemView {
    
    @objc
    func scanButtonMockTapped() {} // empty init
}

// MARK: - Helpers

private extension FormCardNumberItemViewTests {
    
    static let url = URL(string: "https://google.com")!
    static let colorAccuracy: CGFloat = 0.02
    
    func setupSut(
        validator: Validator = ValidatorMock(),
        formatter: Adyen.Formatter = CardNumberFormatter(),
        theme: CheckoutTheme = .default
    ) -> FormCardNumberItemView {
        let item = FormCardNumberItem(cardBrandLogos: [
            .init(url: Self.url, brand: .visa),
            .init(url: Self.url, brand: .masterCard)
        ])
        item.validator = validator
        item.formatter = formatter
        return FormCardNumberItemView(item: item, theme: theme)
    }

    /// Asserts that the most opaque pixel of the image has the given color.
    func expectMostOpaquePixel(
        of image: UIImage,
        toBe color: UIColor,
        file: StaticString = #file,
        line: UInt = #line
    ) throws {
        let width = Int(image.size.width.rounded(.up))
        let height = Int(image.size.height.rounded(.up))
        let context = try XCTUnwrap(CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        UIGraphicsPushContext(context)
        image.draw(in: CGRect(x: 0, y: 0, width: width, height: height))
        UIGraphicsPopContext()

        let pixels = try XCTUnwrap(context.data).assumingMemoryBound(to: UInt8.self)
        let offsets = stride(from: 0, to: width * height * 4, by: 4)
        let offset = try XCTUnwrap(offsets.max { pixels[$0 + 3] < pixels[$1 + 3] })
        let alpha = CGFloat(pixels[offset + 3])
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: nil)

        XCTAssertGreaterThan(alpha, 0, "The image should not be empty", file: file, line: line)
        XCTAssertEqual(CGFloat(pixels[offset]) / alpha, red, accuracy: Self.colorAccuracy, file: file, line: line)
        XCTAssertEqual(CGFloat(pixels[offset + 1]) / alpha, green, accuracy: Self.colorAccuracy, file: file, line: line)
        XCTAssertEqual(CGFloat(pixels[offset + 2]) / alpha, blue, accuracy: Self.colorAccuracy, file: file, line: line)
    }
    
    /// Sets up an expectation that the `handleDidReachMaximumLength` is called exactly once
    func makeExpectation_didReachMaximumLength_once(
        for sut: FormCardNumberItemView,
        panLength: Int,
        file: StaticString = #file,
        line: UInt = #line
    ) -> (delegate: FormTextItemViewDelegate, expectation: XCTestExpectation) {
        
        let expectation = expectation(description: "Handle did reach maximum length was called once")
        let delegate = FormTextItemViewDelegateMock<FormCardNumberItem, FormCardNumberItemView>()
        delegate.handleDidReachMaximumLength = { itemView in
            expectation.fulfill()
        }
        sut.delegate = delegate
        return (delegate, expectation)
    }
    
    /// Sets up an expectation that the `handleDidReachMaximumLength` is never called
    func makeExpectation_didReachMaximumLength_never(
        for sut: FormCardNumberItemView
    ) -> FormTextItemViewDelegate {
        
        let delegate = FormTextItemViewDelegateMock<FormCardNumberItem, FormCardNumberItemView>()
        delegate.handleDidReachMaximumLength = { itemView in
            XCTFail("Should not have called `handleDidReachMaximumLength`")
        }
        sut.delegate = delegate
        return delegate
    }
}
