//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenDropIn
import UIKit

@MainActor
final class PreselectedPaymentMethodRoutingMock: PreselectedPaymentMethodRouting {

    var childRouter: Router?
    var rootViewController: UIViewController = .init()

    // MARK: - presentPaymentMethodList

    var presentPaymentMethodListCallsCount = 0
    var presentPaymentMethodListCalled: Bool {
        presentPaymentMethodListCallsCount > 0
    }

    func presentPaymentMethodList() {
        presentPaymentMethodListCallsCount += 1
    }

    // MARK: - present

    var presentComponentCallsCount = 0
    var presentComponentCalled: Bool {
        presentComponentCallsCount > 0
    }

    var presentComponentReceivedComponent: PaymentComponent?
    func present(component: PaymentComponent) {
        presentComponentCallsCount += 1
        presentComponentReceivedComponent = component
    }
}
