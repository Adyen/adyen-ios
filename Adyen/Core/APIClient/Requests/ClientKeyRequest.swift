//
// Copyright (c) 2020 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import AdyenNetworking
import Foundation

package struct ClientKeyRequest: APIRequest {

    package typealias ResponseType = ClientKeyResponse
    
    package var path: String {
        "checkoutshopper/v1/clientKeys/\(clientKey)"
    }
    
    package let clientKey: String
    
    package var counter: UInt = 0
    
    package var headers: [String: String] = [:]
    
    package let queryParameters: [URLQueryItem] = []
    
    package let method: HTTPMethod = .get
    
    package init(clientKey: String) {
        self.clientKey = clientKey
    }
    
    private enum CodingKeys: CodingKey {}
    
}
