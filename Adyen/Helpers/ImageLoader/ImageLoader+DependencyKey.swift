//
// Copyright (c) 2024 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation
import UIKit

package extension AdyenDependencyValues {
    package var imageLoader: ImageLoading {
        get { self[ImageLoaderKey.self] }
        set { self[ImageLoaderKey.self] = newValue }
    }
}

@MainActor
internal enum ImageLoaderKey: AdyenDependencyKey {
    internal static let liveValue: ImageLoading = ImageLoader()
}
