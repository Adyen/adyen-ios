//
// Copyright (c) 2020 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import Foundation
import UIKit

/// A View Controller wrapper to blur its content when going into the background.
/// Used to wrap view controllers that contain sensitive user info.
package final class SecuredViewController<ChildViewController: UIViewController>: UIViewController {

    private let notificationCenter = NotificationCenter.default

    internal let childViewController: ChildViewController

    private var style: ViewStyle

    private var theme: CheckoutTheme = .init()

    private var blurConstraints: [NSLayoutConstraint]?

    private var backgroundObservers: [Any]?

    package weak var delegate: ViewControllerDelegate?

    override package var preferredContentSize: CGSize {
        get { childViewController.preferredContentSize }
        set { childViewController.preferredContentSize = newValue }
    }

    override package var title: String? {
        get { childViewController.title }
        set { childViewController.title = newValue }
    }

    /// The wrapped screen owns the title and the bar buttons, this wrapper only blurs.
    /// So whoever shows it, pushed or modal, sees the wrapped screen's navigation item.
    override package var navigationItem: UINavigationItem {
        childViewController.navigationItem
    }

    // MARK: - Initializers

    /// Initializes the `SecuredViewController`.
    ///
    /// - Parameter child: The wrapped `UIViewController`.
    /// - Parameter style: The UI style.
    package init(
        child: ChildViewController,
        style: ViewStyle
    ) {
        self.childViewController = child
        self.style = style

        super.init(nibName: nil, bundle: Bundle(for: SecuredViewController.self))
    }

    ///    /// Initializes the `SecuredViewController`.
    ///    ///
    ///    /// - Parameter child: The wrapped `UIViewController`.
    ///    /// - Parameter theme: checkout theme.
    package init(
        child: ChildViewController,
        style: ViewStyle = FormComponentStyle(),
        theme: CheckoutTheme
    ) {
        self.childViewController = child
        self.style = style
        self.theme = theme

        super.init(nibName: nil, bundle: Bundle(for: SecuredViewController.self))
    }

    @available(*, unavailable)
    internal required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        backgroundObservers?.forEach { notificationCenter.removeObserver($0) }
    }

    // MARK: - View lifecycle

    override package func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = theme.colors.background
        addChildViewController()
        listenToBackgroundNotifications()

        delegate?.viewDidLoad(viewController: self)
    }

    override package func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        delegate?.viewDidAppear(viewController: self)
    }

    override package func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        delegate?.viewWillAppear(viewController: self)
    }

    @LazyOptional(initialize: UIVisualEffectView())
    private var blurEffectView: UIVisualEffectView

    private lazy var blurEffect: UIBlurEffect = {
        switch traitCollection.userInterfaceStyle {
        case .dark:
            return UIBlurEffect(style: .dark)
        default:
            return UIBlurEffect(style: .light)
        }
    }()

    private func addChildViewController() {
        addChild(childViewController)
        view.addSubview(childViewController.view)
        childViewController.didMove(toParent: self)

        childViewController.view.adyen.anchor(inside: view)
    }

    private func listenToBackgroundNotifications() {
        var array = [Any]()
        array.append(notificationCenter.addObserver(
            forName: UIApplication.willResignActiveNotification,
            object: nil,
            queue: OperationQueue.main,
            using: { [weak self] _ in self?.addBlur() }
        ))
        array.append(notificationCenter.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil,
            queue: OperationQueue.main,
            using: { [weak self] _ in self?.removeBlur() }
        ))
        backgroundObservers = array
    }

    private func addBlur() {
        view.addSubview(blurEffectView)
        view.backgroundColor = .clear

        blurConstraints = blurEffectView.adyen.anchor(inside: view)

        UIView.animate(withDuration: 0.2, animations: { [weak self] in
            self?.blurEffectView.effect = self?.blurEffect
        })
    }

    private func removeBlur() {
        UIView.animate(
            withDuration: 0.2,
            animations: { [weak self] in self?.blurEffectView.effect = nil },
            completion: { [weak self] _ in
                if let blurConstraints = self?.blurConstraints {
                    NSLayoutConstraint.deactivate(blurConstraints)
                }
                self?.blurEffectView.removeFromSuperview()
                self?.$blurEffectView.reset()
                
                if let theme = self?.theme as? CheckoutTheme {
                    self?.view.backgroundColor = theme.colors.background
                }
            }
        )
    }
}
