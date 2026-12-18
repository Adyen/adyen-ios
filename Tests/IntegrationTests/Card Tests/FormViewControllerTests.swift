//
// Copyright (c) 2024 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenCard
import AdyenNetworking
@_spi(AdyenInternal) @testable import AdyenUI
import XCTest

class FormViewControllerTests: XCTestCase {
    
    func test_moving_firstResponders() throws {
        
        let style = FormComponentStyle()
        
        let formViewController = FormViewController(scrollEnabled: true, style: style, localizationParameters: nil)

        let cardNumberItem = FormCardNumberItem(cardBrandLogos: [], scanCardHandler: nil)
        let securityCodeItem = FormCardSecurityCodeItem(style: style.textField)
        
        formViewController.append(cardNumberItem)
        formViewController.append(securityCodeItem)
        
        setupRootViewController(formViewController)

        let scrollView = try XCTUnwrap(formViewController.view.subviews.filter { $0 is UIScrollView }.first)
        let formView = try XCTUnwrap(scrollView.subviews.filter { $0 is FormView }.first)
        let stackView = try XCTUnwrap(formView.subviews.filter { $0 is UIStackView }.first)
        let cardNumberItemView = try XCTUnwrap(stackView.subviews.first as? FormCardNumberItemView)
        let securityCodeItemView = try XCTUnwrap(stackView.subviews.last as? FormCardSecurityCodeItemView)
        
        cardNumberItemView.becomeFirstResponder()
        XCTAssertTrue(cardNumberItemView.isFirstResponder)
        
        formViewController.didReachMaximumLength(in: cardNumberItemView)
        
        XCTAssertFalse(cardNumberItemView.isFirstResponder)
        XCTAssertTrue(securityCodeItemView.isFirstResponder)
    }

    func test_focusNextInputField() throws {
        // Given
        let style = FormComponentStyle()

        let sut = FormViewController(
            scrollEnabled: true,
            style: style,
            localizationParameters: nil
        )

        let cardNumberItem = FormCardNumberItem(cardBrandLogos: [], scanCardHandler: nil)
        cardNumberItem.setCardNumber("4111 1111 1111 1111")
        let securityCodeItem = FormCardSecurityCodeItem(style: style.textField)
        securityCodeItem.value = "737"
        let cardHolderItem = FormTextInputItem(style: style.textField)

        sut.append(cardNumberItem)
        sut.append(securityCodeItem)
        sut.append(cardHolderItem)

        setupRootViewController(sut)

        // When
        sut.focusNextInputField()

        // Then
        let scrollView = try XCTUnwrap(
            sut.view.subviews.filter { $0 is UIScrollView
            }.first
        )
        let formView = try XCTUnwrap(scrollView.subviews.filter { $0 is FormView }.first)
        let stackView = try XCTUnwrap(formView.subviews.filter { $0 is UIStackView }.first)
        let cardHolderItemView = try XCTUnwrap(stackView.subviews.last as? FormTextInputItemView)

        XCTAssertTrue(cardHolderItemView.isFirstResponder)
    }

    func test_scrollView_whenKeyboardFrameChanges_shouldUpdateBottomInsets() throws {
        let (sut, scrollView) = try makeSUT()

        postKeyboardFrameChange(to: makeKeyboardFrame(withHeight: 100))

        expectBottomInsets(in: scrollView, toBe: 100)

        postKeyboardFrameChange(to: .zero)

        expectBottomInsets(in: scrollView, toBe: .zero)
    }

    /// The shopper opens the payment form: the first field gets the cursor and the keyboard opens.
    func test_viewDidAppear_onFirstAppearance_shouldFocusFirstField() throws {
        // Given
        let (sut, _) = try makeSUTInNavigationStack()

        let textItemViews = try textItemViews(from: sut)

        // Then
        wait(until: { textItemViews[0].isFirstResponder })
        XCTAssertTrue(textItemViews[0].isFirstResponder)
    }

    /// The shopper opens a screen pushed on top of the form, like the country picker in Drop-in, and comes back.
    /// The form appears again, but must not move the cursor back to its first field.
    /// The test focuses the second field because UIKit itself may restore focus to the field that was
    /// active before the push — the assertion is only that the first field does not get focus back.
    func test_viewDidAppear_afterReturningFromPushedScreen_shouldNotMoveFocusToFirstField() throws {
        // Given
        let (sut, navigationController) = try makeSUTInNavigationStack()

        let textItemViews = try textItemViews(from: sut)
        let firstField = textItemViews[0]
        let secondField = textItemViews[1]
        wait(until: { firstField.isFirstResponder })
        secondField.becomeFirstResponder()
        XCTAssertTrue(secondField.isFirstResponder)
        secondField.resignFirstResponder()

        // When
        navigationController.pushViewController(UIViewController(), animated: false)
        wait(until: { sut.didDisappear }) // Waiting until the pushed screen has covered the form

        navigationController.popViewController(animated: false)
        wait(until: { sut.didAppearCount == 2 })

        // Then
        XCTAssertFalse(firstField.isFirstResponder)
    }

    /// The form sets its own margins instead of relying on the default view margins, which some devices leave at zero.
    func test_itemViews_whenLaidOut_shouldBeInsetFromFormEdgesAndEachOther() throws {
        // Given
        let expectedInset: CGFloat = 16
        let sut = FormViewController(scrollEnabled: true, style: FormComponentStyle(), localizationParameters: nil)
        sut.append(FormButtonItem())
        sut.append(FormButtonItem())

        // When
        setupRootViewController(sut)
        sut.view.layoutIfNeeded()

        // Then
        let buttonFrames = try itemViews(ofType: FormButtonItemView.self, from: sut).map {
            $0.button.convert($0.button.bounds, to: sut.view)
        }
        XCTAssertEqual(buttonFrames.count, 2)
        let safeAreaFrame = sut.view.safeAreaLayoutGuide.layoutFrame

        XCTAssertEqual(buttonFrames[0].minX - safeAreaFrame.minX, expectedInset, accuracy: 0.1)
        XCTAssertEqual(safeAreaFrame.maxX - buttonFrames[0].maxX, expectedInset, accuracy: 0.1)
        XCTAssertEqual(buttonFrames[1].minY - buttonFrames[0].maxY, expectedInset, accuracy: 0.1)
    }
}

private extension FormViewControllerTests {

    func makeSUTInNavigationStack() throws -> (sut: DidAppearCountingFormViewController, navigationController: UINavigationController) {
        let sut = DidAppearCountingFormViewController(
            scrollEnabled: true,
            style: FormComponentStyle(),
            localizationParameters: nil
        )
        sut.append(FormTextInputItem(style: FormComponentStyle().textField))
        sut.append(FormTextInputItem(style: FormComponentStyle().textField))

        let navigationController = UINavigationController(rootViewController: sut)
        setupRootViewController(navigationController)
        return (sut, navigationController)
    }

    func textItemViews(
        from sut: FormViewController,
        file: StaticString = #file,
        line: UInt = #line
    ) throws -> [FormTextInputItemView] {
        try itemViews(ofType: FormTextInputItemView.self, from: sut, file: file, line: line)
    }

    func itemViews<ItemView: UIView>(
        ofType type: ItemView.Type,
        from sut: FormViewController,
        file: StaticString = #file,
        line: UInt = #line
    ) throws -> [ItemView] {
        let scrollView = try XCTUnwrap(
            sut.view.subviews.first(where: { $0 is UIScrollView }) as? UIScrollView,
            file: file,
            line: line
        )
        let formView = try XCTUnwrap(
            scrollView.subviews.first(where: { $0 is FormView }) as? FormView,
            file: file,
            line: line
        )
        let stackView = try XCTUnwrap(
            formView.subviews.first(where: { $0 is UIStackView }) as? UIStackView,
            file: file,
            line: line
        )
        return stackView.subviews.compactMap { $0 as? ItemView }
    }

    func makeSUT(
        file: StaticString = #file,
        line: UInt = #line
    ) throws -> (sut: FormViewController, scrollView: UIScrollView) {
        let sut = FormViewController(scrollEnabled: true, style: FormComponentStyle(), localizationParameters: nil)

        sut.loadViewIfNeeded()

        let scrollView = try makeScrollView(from: sut, file: file, line: line)
        return (sut, scrollView)
    }

    func makeScrollView(
        from sut: FormViewController,
        file: StaticString = #file,
        line: UInt = #line
    ) throws -> UIScrollView {
        try XCTUnwrap(sut.view.subviews.first(where: { $0 is UIScrollView }) as? UIScrollView, file: file, line: line)
    }

    func makeKeyboardFrame(withHeight height: CGFloat) -> CGRect {
        CGRect(
            x: UIScreen.main.bounds.minX,
            y: UIScreen.main.bounds.maxY - height,
            width: UIScreen.main.bounds.width,
            height: height
        )
    }

    func postKeyboardFrameChange(to frame: CGRect) {
        NotificationCenter.default.post(
            name: UIResponder.keyboardWillChangeFrameNotification,
            object: nil,
            userInfo: [
                UIResponder.keyboardFrameEndUserInfoKey: frame,
                UIResponder.keyboardAnimationDurationUserInfoKey: 0.25,
                UIResponder.keyboardAnimationCurveUserInfoKey: UIView.AnimationCurve.easeInOut.rawValue
            ]
        )
    }

    func expectBottomInsets(
        in scrollView: UIScrollView,
        toBe expectedInset: CGFloat,
        file: StaticString = #file,
        line: UInt = #line
    ) {
        wait(
            until: {
                abs(scrollView.contentInset.bottom - expectedInset) < 0.1
                    && abs(scrollView.verticalScrollIndicatorInsets.bottom - expectedInset) < 0.1
            },
            timeout: 1.0,
            file: file,
            line: line
        )

        XCTAssertEqual(scrollView.contentInset.bottom, expectedInset, accuracy: 0.1, file: file, line: line)
        XCTAssertEqual(scrollView.verticalScrollIndicatorInsets.bottom, expectedInset, accuracy: 0.1, file: file, line: line)
    }
}

/// Records when the form appears and disappears, so the tests can wait for a real push and pop.
/// Without it, a push and pop without animation can finish before `viewDidAppear` runs again, and the tests would not exercise the second appearance.
private class DidAppearCountingFormViewController: FormViewController {
    private(set) var didAppearCount = 0
    private(set) var didDisappear = false
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        didAppearCount += 1
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        didDisappear = true
    }
}
