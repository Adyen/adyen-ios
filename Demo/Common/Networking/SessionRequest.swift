//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import AdyenNetworking
import AdyenUI
import Foundation
import UIKit

internal struct DemoSessionInstallmentOptions: Encodable, Equatable {
    internal let plans: [String]
    internal let preselectedValue: Int
    internal let values: [Int]
}

internal extension DemoAppSettings {
    var sessionInstallmentOptions: [String: DemoSessionInstallmentOptions]? {
        let values = DemoAppSettings.installmentMonthValues
        let regularPlan = Installments.Plan.regular.rawValue
        let revolvingPlan = Installments.Plan.revolving.rawValue
        let preselectedValue = DemoAppSettings.installmentPreselectedValue

        switch cardSettings.resolvedInstallmentOptionsMode {
        case .none:
            return nil
        case .defaultOptions:
            return ["card": .init(plans: [regularPlan], preselectedValue: preselectedValue, values: values)]
        case .defaultWithRevolving:
            return ["card": .init(plans: [regularPlan, revolvingPlan], preselectedValue: preselectedValue, values: values)]
        case .cardBasedVisa:
            return ["visa": .init(plans: [regularPlan], preselectedValue: preselectedValue, values: values)]
        }
    }
}

internal struct SessionRequest: APIRequest {
    
    internal typealias ResponseType = SessionResponse
    
    internal let path = "sessions"
    
    internal let payable: Bool
    
    internal var counter: UInt = 0
    
    internal var method: HTTPMethod = .post
    
    internal var headers: [String: String] = [:]
    
    internal var queryParameters: [URLQueryItem] = []
    
    internal init(payable: Bool = true) {
        self.payable = payable
    }
    
    internal func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        let currentConfiguration = ConfigurationConstants.current
        
        try container.encode(payable, forKey: .payable)
        try container.encode(currentConfiguration.countryCode, forKey: .countryCode)
        try container.encode(Locale.current.identifier, forKey: .shopperLocale)
        try container.encode(ConfigurationConstants.shopperEmail, forKey: .shopperEmail)
        try container.encode(ConfigurationConstants.shopperReference, forKey: .shopperReference)
        try container.encode(currentConfiguration.merchantAccount, forKey: .merchantAccount)
        try container.encode(currentConfiguration.amount, forKey: .amount)
        try container.encode(ConfigurationConstants.returnUrl.absoluteString, forKey: .returnUrl)
        try container.encode(ConfigurationConstants.reference, forKey: .reference)
        try container.encode("ios", forKey: .channel)
        try container.encode(ConfigurationConstants.lineItems, forKey: .lineItems)
        try container.encode(ConfigurationConstants.mandate, forKey: .mandate)

        if currentConfiguration.cardSettings.resolvedSplitCardFundingSources {
            try container.encode(true, forKey: .splitCardFundingSources)
        }
        
        if let installmentOptions = currentConfiguration.sessionInstallmentOptions {
            try container.encode(installmentOptions, forKey: .installmentOptions)
            try container.encode(
                currentConfiguration.cardSettings.showsInstallmentAmount,
                forKey: .showInstallmentAmount
            )
        }

        let showStorePaymentMethod = ConfigurationConstants.current.cardSettings.showStorePaymentMethod
        try container.encode(showStorePaymentMethod ? "askForConsent" : "disabled", forKey: .storePaymentMethodMode)
        if showStorePaymentMethod {
            AdyenAssertion.assert(
                message: "API version should be v70 or above to apply card component's store payment method field",
                condition: ConfigurationConstants.demoServerEnvironment.version < 70
            )
            try container.encode(ConfigurationConstants.recurringProcessingModel, forKey: .recurringProcessingModel)
        }
        
        if currentConfiguration.dropInSettings.showRemovePaymentMethodButton {
            try container.encode(true, forKey: .showRemovePaymentMethodButton)
        }
        
        let configuration: AuthenticationData.AuthenticationConfiguration = currentConfiguration.threeDSConfigurationSettings.allowForceCardRedirectAction ?
            .cardRedirectAction : .nativeThreeDSAction
        try container.encodeIfPresent(
            AuthenticationData(configuration: configuration),
            forKey: .authenticationData
        )
    }
    
    internal enum CodingKeys: CodingKey {
        case countryCode
        case merchantAccount
        case amount
        case order
        case payable
        case returnUrl
        case reference
        case shopperLocale
        case shopperEmail
        case shopperReference
        case channel
        case additionalData
        case lineItems
        case installmentOptions
        case storePaymentMethodMode
        case recurringProcessingModel
        case showInstallmentAmount
        case showRemovePaymentMethodButton
        case mandate
        case splitCardFundingSources
        case authenticationData
    }
    
}

internal struct SessionPatchRequest: APIRequest {
    
    internal typealias ResponseType = SessionPatchResponse
    
    internal let sessionId: String
    
    internal let sessionData: String
    
    internal let amount: Amount
    
    internal let payable = true
    
    internal var path: String {
        "sessions/\(sessionId)"
    }
    
    internal var counter: UInt = 0
    
    internal var method: HTTPMethod = .patch
    
    internal var headers: [String: String] = [:]
    
    internal var queryParameters: [URLQueryItem] = []
    
    internal func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(sessionData, forKey: .sessionData)
        try container.encode(amount, forKey: .amount)
        try container.encode(payable, forKey: .payable)
    }
    
    internal enum CodingKeys: CodingKey {
        case sessionData
        case amount
        case payable
    }
}

extension SessionResponse: Response {}

internal struct SessionPatchResponse: Response {
    
    internal let sessionData: String
    
    private enum CodingKeys: String, CodingKey {
        case sessionData
    }
}

private struct AuthenticationData: Encodable {
    struct ThreeDSRequestData: Encodable {
        enum NativeThreeDS: String, Encodable {
            case preferred
            case disabled
        }

        let nativeThreeDS: NativeThreeDS
    }

    let threeDSRequestData: ThreeDSRequestData
    
    enum AuthenticationConfiguration {
        case nativeThreeDSAction
        case cardRedirectAction
    }
    
    init?(configuration: AuthenticationConfiguration) {
        switch configuration {
        case .cardRedirectAction:
            self.threeDSRequestData = ThreeDSRequestData(nativeThreeDS: .disabled)
        case .nativeThreeDSAction:
            return nil
        }
    }
}
