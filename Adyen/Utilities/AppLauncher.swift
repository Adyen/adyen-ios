//
// Copyright (c) 2020 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation
import UIKit

/// Handles opening third party apps.
package protocol AnyAppLauncher {
    func openCustomSchemeUrl(_ url: URL, completion: ((Bool) -> Void)?)
    func openUniversalAppUrl(_ url: URL, completion: ((Bool) -> Void)?)
}

/// Handles opening third party apps.
package struct AppLauncher: AnyAppLauncher {

    package init() { /* Empty initializer */ }
    
    package func openCustomSchemeUrl(_ url: URL, completion: ((Bool) -> Void)?) {
        UIApplication.shared.open(url, options: [:], completionHandler: completion)
    }
    
    package func openUniversalAppUrl(_ url: URL, completion: ((Bool) -> Void)?) {
        UIApplication.shared.open(
            url,
            options: [UIApplication.OpenExternalURLOptionsKey.universalLinksOnly: true],
            completionHandler: completion
        )
    }
    
}
