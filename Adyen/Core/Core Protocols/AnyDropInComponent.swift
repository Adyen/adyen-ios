//
// Copyright (c) 2022 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation
import UIKit

/// Any DropIn Component.
package protocol AnyDropInComponent: Component {

    var viewController: UIViewController { get }

    /// The delegate of the DropIn component.
    var delegate: DropInComponentDelegate? { get set }

    /// Reloads the DropIn with a partial payment order and a new `PaymentMethodsModel` object.
    ///
    /// - Parameter order: The partial payment order.
    /// - Parameter paymentMethods: The new payment methods.
    /// - Throws: `PartialPaymentError.missingOrderData` in case `order.orderData` is `nil`.
    func reload(
        with order: PartialPaymentOrder,
        _ paymentMethods: PaymentMethodsModel
    ) throws

    func endPaymentAttempt()
}
