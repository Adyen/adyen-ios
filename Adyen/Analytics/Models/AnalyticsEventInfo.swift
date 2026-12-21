//
// Copyright (c) 2024 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Represents an info event  in the analytics scheme that can occur
/// multiple times during the checkout flow, such as input field focus/unfocus etc.
package struct AnalyticsEventInfo: AnalyticsEvent {
    
    package var id: String = UUID().uuidString
    
    package var timestamp = Int(Date().timeIntervalSince1970 * 1000) // Backend expect milliseconds as Int

    package var component: String
    
    package var type: InfoType
    
    package var target: AnalyticsEventTarget?
    
    package var isStoredPaymentMethod: Bool?
    
    package var brand: String?
    
    package var issuer: String?
    
    package var validationErrorCode: String?
    
    package var validationErrorMessage: String?
    
    package var configData: AnalyticsStringDictionaryConvertible?

    package enum InfoType: String, Encodable {
        case selected = "Selected"
        case focus = "Focus"
        case unfocus = "Unfocus"
        case validationError = "ValidationError"
        case rendered = "Rendered"
        case input = "Input"
        case displayed = "Displayed"
        case clicked = "Clicked"
    }
    
    package init(component: String, type: InfoType) {
        self.component = component
        self.type = type
    }
    
    package func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.id, forKey: .id)
        try container.encode(self.timestamp, forKey: .timestamp)
        try container.encode(self.component, forKey: .component)
        try container.encode(self.type, forKey: .type)
        try container.encodeIfPresent(self.target, forKey: .target)
        try container.encodeIfPresent(self.isStoredPaymentMethod, forKey: .isStoredPaymentMethod)
        try container.encodeIfPresent(self.brand, forKey: .brand)
        try container.encodeIfPresent(self.issuer, forKey: .issuer)
        try container.encodeIfPresent(self.validationErrorCode, forKey: .validationErrorCode)
        try container.encodeIfPresent(self.validationErrorMessage, forKey: .validationErrorMessage)
        try container.encodeIfPresent(self.configData?.stringOnlyDictionary, forKey: .configData)
    }
    
    private enum CodingKeys: CodingKey {
        case id
        case timestamp
        case component
        case type
        case target
        case isStoredPaymentMethod
        case brand
        case issuer
        case validationErrorCode
        case validationErrorMessage
        case configData
    }
}

/// Protocol that requires a string only dictionary for analytics. Only meant for analytics as it uses mirroring.
package protocol AnalyticsStringDictionaryConvertible: Encodable {
    var stringOnlyDictionary: [String: String]? { get }
}

package extension AnalyticsStringDictionaryConvertible {
    var stringOnlyDictionary: [String: String]? {
        var dictionary = [String: String]()
        
        let mirror = Mirror(reflecting: self)
        mirror.children.forEach { child in
            guard let label = child.label, let value = child.value as? LosslessStringConvertible else { return }
            dictionary[label] = String(value)
        }
        return dictionary
    }
}
