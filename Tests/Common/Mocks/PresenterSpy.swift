//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import UIKit

/// Records every screen a component asks to show or close, so a test can check where it went.
final class PresenterSpy: ViewControllerPresenter {

    private(set) var presentations: [(viewController: UIViewController, animated: Bool)] = []
    private(set) var dismissals: [(viewController: UIViewController, animated: Bool)] = []

    /// The last screen the component asked to show.
    var presentedViewController: UIViewController? {
        presentations.last?.viewController
    }

    /// The last screen the component asked to close.
    var dismissedViewController: UIViewController? {
        dismissals.last?.viewController
    }

    func presentViewController(_ viewController: UIViewController, animated: Bool) {
        presentations.append((viewController, animated))
    }

    func dismissViewController(_ viewController: UIViewController, animated: Bool) {
        dismissals.append((viewController, animated))
    }
}
