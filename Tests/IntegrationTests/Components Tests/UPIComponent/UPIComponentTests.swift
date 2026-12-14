//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenComponents
@_spi(AdyenInternal) @testable import AdyenUI
import XCTest

@MainActor
class UPIComponentTests: XCTestCase {
    
    func test_init_withApps() throws {
        let sut = try UPIComponent(
            paymentMethod: AdyenCoder.decode(upiWithApps),
            context: Dummy.context
        )
        
        XCTAssertEqual(sut.currentSelectedItemIdentifier, nil)
    }
    
    func test_init_withoutApps_shouldSetSelectedItemIdentifierToNil() throws {
        let sut = try UPIComponent(
            paymentMethod: AdyenCoder.decode(upi),
            context: Dummy.context
        )
        
        XCTAssertEqual(sut.currentSelectedItemIdentifier, nil)
    }

    func test_paymentMethodType_isUpi() throws {
        let sut = try UPIComponent(
            paymentMethod: AdyenCoder.decode(upi),
            context: Dummy.context
        )

        XCTAssertEqual(sut.paymentMethod.type, .upi)
    }

    func test_requiresKeyboardInput() throws {
        let sut = try UPIComponent(
            paymentMethod: AdyenCoder.decode(upi),
            context: Dummy.context
        )
        
        let securedViewController = try XCTUnwrap(sut.viewController as? SecuredViewController<FormViewController>)
        let childViewController = securedViewController.childViewController

        XCTAssertTrue(childViewController.requiresKeyboardInput)
    }

    func testSubmit_shouldCallPaymentDelegateDidSubmit() throws {
        // Given
        let paymentMethod: UPIPaymentMethodModel = try AdyenCoder.decode(upi)
        let sut = UPIComponent(
            paymentMethod: paymentMethod,
            context: Dummy.context
        )

        setupRootViewController(sut.viewController)

        let delegateMock = PaymentComponentDelegateMock()
        sut.delegate = delegateMock

        let vpaInputItem: FormTextItemView<FormTextInputItem> = try XCTUnwrap(sut.viewController.view.findView(with: "AdyenComponents.UPIComponent.virtualPaymentAddressInputItem"))
        self.populate(textItemView: vpaInputItem, with: "testvpa@icici")

        // When
        sut.performSubmit()

        // Then
        XCTAssertEqual(delegateMock.didSubmitCallsCount, 1)
    }
}
