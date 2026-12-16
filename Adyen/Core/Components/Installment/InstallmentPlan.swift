//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

/// An installment plan type.
package enum InstallmentPlan: String, Codable {
    /// Regular, monthly installment payments.
    case regular

    /// Revolving plan, specific to some countries.
    case revolving
}
