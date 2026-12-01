//
// Copyright (c) 2020 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
@preconcurrency import Adyen3DS2
import Foundation

@MainActor
internal protocol AnyADYService {
    func service(
        with parameters: ADYServiceParameters,
        appearanceConfiguration: ADYAppearanceConfiguration,
        completionHandler: @escaping @MainActor (_ service: AnyADYService) -> Void
    )

    func transaction(withMessageVersion: String) throws -> AnyADYTransaction
}

@MainActor
internal final class ADYServiceAdapter: AnyADYService {

    private var service: ADYService?

    internal func service(
        with parameters: ADYServiceParameters,
        appearanceConfiguration: ADYAppearanceConfiguration,
        completionHandler: @escaping @MainActor (AnyADYService) -> Void
    ) {
        ADYService.service(with: parameters, appearanceConfiguration: appearanceConfiguration) { [weak self] service in
            // The 3DS2 SDK delivers its callbacks on the main thread.
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.service = service
                completionHandler(self)
            }
        }
    }

    internal func transaction(withMessageVersion: String) throws -> AnyADYTransaction {
        guard let service else {
            throw UnknownError.serviceIsNil
        }
        return try service.transaction(withMessageVersion: withMessageVersion)
    }

}
