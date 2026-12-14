//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/**
 A collection of available payment methods.

 - SeeAlso:
 [API Reference](https://docs.adyen.com/api-explorer/#/CheckoutService/latest/post/paymentMethods__section_resParams)
 */
package struct PaymentMethodsModel: Codable {

    /// The already paid payment methods, in case of partial payments.
    package var paid: [PaymentMethodModel] = []
    
    /// The regular payment methods.
    package var regular: [PaymentMethodModel]
    
    /// The stored payment methods.
    package var stored: [StoredPaymentMethodModel]
    
    /// Initializes the PaymentMethodsModel.
    ///
    /// - Parameters:
    ///   - regular: An array of the regular payment methods.
    ///   - stored: An array of the stored payment methods.
    package init(regular: [PaymentMethodModel], stored: [StoredPaymentMethodModel]) {
        self.regular = regular
        self.stored = stored
    }
    
    /// Returns the first available payment method of the given type.
    ///
    /// - Parameter type: The type of payment method to retrieve.
    /// - Returns: The first available payment method of the given type, or `nil` if none could be found.
    package func paymentMethod<T: PaymentMethodModel>(ofType type: T.Type) -> T? {
        regular.first { $0 is T } as? T
    }
    
    /// Returns the first available payment method of the given type and also passes the predicate closure.
    ///
    /// - Parameters:
    ///   - type: The type of payment method to retrieve.
    ///   - predicate: A closure that takes a `PaymentMethodModel` of the payment methods list as
    ///   its argument and returns a Boolean value indicating whether the
    ///   `PaymentMethodModel` is a match.
    /// - Returns: The first available payment method of the given type and passes the predicate closure, or `nil` if none could be found.
    package func paymentMethod<T: PaymentMethodModel>(
        ofType type: T.Type,
        where predicate: (T) -> Bool
    ) -> T? {
        regular.compactMap { $0 as? T }.first(where: predicate)
    }
    
    /// Returns the first available payment method of the given `PaymentMethodType`.
    ///
    /// - Parameter type: The `PaymentMethodType` of payment method to retrieve.
    /// - Returns: The first available payment method of the given type, or `nil` if none could be found.
    package func paymentMethod(ofType type: PaymentMethodType) -> PaymentMethodModel? {
        regular.first { $0.type == type }
    }
    
    /// Returns the first available payment method of the given `PaymentMethodType` and passes the predicate closure.
    ///
    /// - Parameters:
    ///   - type: The `PaymentMethodType` of payment method to retrieve.
    ///   - predicate: A closure that takes a `PaymentMethodModel` of the payment methods list as
    ///   its argument and returns a Boolean value indicating whether the
    ///   `PaymentMethodModel` is a match.
    /// - Returns: The first available payment method of the given type and passes the predicate closure, or `nil` if none could be found.
    package func paymentMethod<T: PaymentMethodModel>(
        ofType type: PaymentMethodType,
        where predicate: (T) -> Bool
    ) -> T? {
        regular.filter { $0.type == type }.compactMap { $0 as? T }.first(where: predicate)
    }
    
    // MARK: - Decoding
    
    package init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        self.regular = try container.decode(
            [AnyPaymentMethod].self,
            forKey: .regular
        ).compactMap(\.value)
        
        self.stored = try container.decodeIfPresent(
            [AnyPaymentMethod].self,
            forKey: .stored
        )?.compactMap {
            $0.value as? StoredPaymentMethodModel
        } ?? []
    }
    
    package func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(
            regular.map(\.toAnyPaymentMethod),
            forKey: .regular
        )
        
        try container.encode(
            stored.map(\.toAnyPaymentMethod),
            forKey: .stored
        )
    }
    
    internal enum CodingKeys: String, CodingKey {
        case regular = "paymentMethods"
        case stored = "storedPaymentMethods"
    }
    
}
