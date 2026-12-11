//
// Copyright (c) 2020 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Cash App Pay payment method
package struct CashAppPayPaymentMethodModel: PaymentMethodModel {
   
    package let type: PaymentMethodType
    
    package let name: String
    
    /// Client key that Cash App uses to attribute API calls.
    package let clientId: String
    
    /// ID of the client or brand account that will charge customers.
    package let scopeId: String
    
    package init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.type = try container.decode(PaymentMethodType.self, forKey: .type)
        self.name = try container.decode(String.self, forKey: .name)
        
        let configuration = try container.nestedContainer(keyedBy: CodingKeys.Configuration.self, forKey: .configuration)
        self.clientId = try configuration.decode(String.self, forKey: .clientId)
        self.scopeId = try configuration.decode(String.self, forKey: .scopeId)
    }
    
    package func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        try container.encode(type, forKey: .type)
        try container.encode(name, forKey: .name)
        
        var configuration = container.nestedContainer(keyedBy: CodingKeys.Configuration.self, forKey: .configuration)
        try configuration.encode(clientId, forKey: .clientId)
        try configuration.encode(scopeId, forKey: .scopeId)
    }

    // MARK: - Private

    private enum CodingKeys: String, CodingKey {
        case type
        case name
        case configuration
        
        enum Configuration: String, CodingKey {
            case clientId
            case scopeId
        }
    }
}

// MARK: - PaymentComponentBuildable

extension CashAppPayPaymentMethodModel: PaymentComponentBuildable {
    package func buildComponent(using builder: any PaymentComponentBuilder) -> PaymentComponent? {
        builder.build(paymentMethod: self)
    }
}
