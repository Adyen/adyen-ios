//
// Copyright (c) 2021 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// The model to create an installments instance.
package struct Installments: Encodable, Equatable {
    
    /// Selected total months of the installments.
    package let totalMonths: Int
    
    /// Selected plan
    package let plan: InstallmentPlan
    
    package func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        try container.encode(totalMonths, forKey: .totalMonths)
        try container.encode(plan.rawValue, forKey: .plan)
    }
    
    private enum CodingKeys: String, CodingKey {
        case totalMonths = "value"
        case plan
    }
    
    /// Creates a new `Installments` instance.
    /// - Parameters:
    ///   - totalMonths: Total month value of the installments.
    ///   - plan: Selected plan.
    package init(totalMonths: Int, plan: InstallmentPlan) {
        self.totalMonths = totalMonths
        self.plan = plan
    }
}
