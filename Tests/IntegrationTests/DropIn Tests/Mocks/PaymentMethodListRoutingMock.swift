//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenDropIn
import UIKit

@MainActor
final class PaymentMethodListRoutingMock: PaymentMethodListRouting {

    var childRouter: Router?
    var rootViewController: UIViewController = .init()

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

    // MARK: - presentStoredPaymentMethodManagement

    var presentStoredPaymentMethodManagementCallsCount = 0
    var presentStoredPaymentMethodManagementCalled: Bool {
        presentStoredPaymentMethodManagementCallsCount > 0
    }

    func presentStoredPaymentMethodManagement() {
        presentStoredPaymentMethodManagementCallsCount += 1
    }
}
