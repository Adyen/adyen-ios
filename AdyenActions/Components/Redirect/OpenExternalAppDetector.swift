//
// Copyright (c) 2023 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import UIKit

// MARK: - ApplicationStateProviding

@MainActor
internal protocol ApplicationStateProviding: Sendable {
    
    var applicationState: UIApplication.State { get }
}

private extension UIApplication.State {
    
    /// Whether or not the application is currently `.active`
    var isActive: Bool {
        switch self {
        case .active, .inactive: return true
        case .background: return false
        @unknown default: return false
        }
    }
}

extension UIApplication: ApplicationStateProviding {}

// MARK: - OpenExternalAppDetecting

/// Detects if an external app was opened
@MainActor
internal protocol OpenExternalAppDetecting: Sendable {
    /// Calls a completion handler indicating whether or not an external app was opened
    func checkIfExternalAppDidOpen(_ completion: @escaping @MainActor @Sendable (_ didOpenExternalApp: Bool) -> Void)
}

// MARK: - OpenExternalAppDetector

internal struct OpenExternalAppDetector: OpenExternalAppDetecting {
    
    private let applicationStateProvider: ApplicationStateProviding
    private let detectionDelay: Duration
    
    internal init(
        applicationStateProvider: ApplicationStateProviding = UIApplication.shared,
        detectionDelay: Duration = .seconds(1)
    ) {
        self.applicationStateProvider = applicationStateProvider
        self.detectionDelay = detectionDelay
    }
    
    internal func checkIfExternalAppDidOpen(_ completion: @escaping @MainActor @Sendable (Bool) -> Void) {
        Task { [applicationStateProvider, detectionDelay] in
            try? await Task.sleep(for: detectionDelay)
            completion(!applicationStateProvider.applicationState.isActive)
        }
    }
}
