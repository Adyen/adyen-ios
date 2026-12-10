//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import SwiftUI
import UIKit

internal final class ComponentsViewController: UIViewController {
    
    private lazy var componentsView = ComponentsView()
    
    private var currentExample: ExampleContainer?

    private var dropInExample: DropInExample {
        let dropIn = DropInExample()
        dropIn.presenter = self
        return dropIn
    }

    private var dropInAdvancedFlowExample: DropInAdvancedFlowExample {
        let dropInAdvancedFlow = DropInAdvancedFlowExample()
        dropInAdvancedFlow.presenter = self
        return dropInAdvancedFlow
    }

    private var cardComponentAdvancedFlowExample: CardComponentAdvancedFlowExample {
        let cardComponentAdvancedFlow = CardComponentAdvancedFlowExample()
        cardComponentAdvancedFlow.presenter = self
        return cardComponentAdvancedFlow
    }

    private var cardComponentExample: CardComponentExample {
        let cardComponentExample = CardComponentExample()
        cardComponentExample.presenter = self
        return cardComponentExample
    }
    
    private var issuerListComponentExample: IssuerListComponentExample {
        let issuerListComponent = IssuerListComponentExample()
        issuerListComponent.presenter = self
        return issuerListComponent
    }
    
    private var issuerListComponentAdvancedFlowExample: IssuerListComponentAdvancedFlowExample {
        let issuerListComponent = IssuerListComponentAdvancedFlowExample()
        issuerListComponent.presenter = self
        return issuerListComponent
    }
    
    private var genericPaymentComponentExample: GenericPaymentComponentExample {
        let genericPaymentComponentExample = GenericPaymentComponentExample()
        genericPaymentComponentExample.presenter = self
        return genericPaymentComponentExample
    }

    private var genericPaymentComponentWithUIExample: GenericPaymentComponentWithUIExample {
        let genericPaymentComponentWithUIExample = GenericPaymentComponentWithUIExample()
        genericPaymentComponentWithUIExample.presenter = self
        return genericPaymentComponentWithUIExample
    }
    
    private var genericPaymentComponentAdvancedFlow: GenericPaymentComponentAdvancedFlow {
        let genericPaymentComponentExample = GenericPaymentComponentAdvancedFlow()
        genericPaymentComponentExample.presenter = self
        return genericPaymentComponentExample
    }

    private func applePayComponentAdvancedFlowExample(usesOwnApplePayButton: Bool) -> ApplePayComponentAdvancedFlowExample {
        let applePayComponentAdvancedFlow = ApplePayComponentAdvancedFlowExample(usesOwnApplePayButton: usesOwnApplePayButton)
        applePayComponentAdvancedFlow.presenter = self
        return applePayComponentAdvancedFlow
    }

    private func applePayComponentExample(usesOwnApplePayButton: Bool) -> ApplePayComponentExample {
        let applePayComponent = ApplePayComponentExample(usesOwnApplePayButton: usesOwnApplePayButton)
        applePayComponent.presenter = self
        return applePayComponent
    }
    
    private var blikAdvancedFlowExample: BLIKComponentAdvancedFlowExample {
        let blikAdvanced = BLIKComponentAdvancedFlowExample()
        blikAdvanced.presenter = self
        return blikAdvanced
    }
    
    private var blikExample: BLIKComponentExample {
        let blikAdvanced = BLIKComponentExample()
        blikAdvanced.presenter = self
        return blikAdvanced
    }
    
    // MARK: - View
    
    override internal func loadView() {
        view = componentsView
    }
    
    override internal func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = "Components"
        componentsView.items = [
            [ComponentsItem(title: "Drop In", selectionHandler: presentDropInComponent)],
            [
                ComponentsItem(title: "Card", selectionHandler: presentCardComponent),
                ComponentsItem(title: "BLIK Component", selectionHandler: presentBlikComponent),
                ComponentsItem(
                    title: "Issuer List",
                    subtitle: "e.g. Open Banking, ...",
                    selectionHandler: presentIssuerListComponent
                ),
                ComponentsItem(
                    title: "Generic/Redirect Payment",
                    subtitle: "e.g. iDEAL, PayPal, Alipay, ...",
                    selectionHandler: presentGenericPaymentComponent
                ),
                ComponentsItem(
                    title: "Generic Payment (default UI)",
                    subtitle: "Presents the component's own pay button UI",
                    selectionHandler: presentGenericPaymentComponentWithUI
                )
            ],
            [
                ComponentsItem(title: "Apple Pay", selectionHandler: presentApplePayWithOwnButton),
                ComponentsItem(
                    title: "Apple Pay (default UI)",
                    subtitle: "Presents the component's own Apple Pay button",
                    selectionHandler: presentApplePayComponent
                )
            ],
            [
                ComponentsItem(
                    title: "Actions",
                    subtitle: "Test action UIs directly, e.g. Voucher",
                    selectionHandler: presentActions
                )
            ]
        ]
        
        addConfigurationButton()
    }
    
    // MARK: - Private
    
    private func start(_ example: some InitialDataFlowProtocol) {
        currentExample = .session(example)
        example.start()
    }
    
    private func start(_ example: some InitialDataAdvancedFlowProtocol) {
        currentExample = .advanced(example)
        example.start()
    }
    
    // MARK: - DropIn Component

    internal func presentDropInComponent() {
        if componentsView.isUsingSession {
            start(dropInExample)
        } else {
            start(dropInAdvancedFlowExample)
        }
    }

    // MARK: - Components

    internal func presentCardComponent() {
        if componentsView.isUsingSession {
            start(cardComponentExample)
        } else {
            start(cardComponentAdvancedFlowExample)
        }
    }
    
    internal func presentIssuerListComponent() {
        if componentsView.isUsingSession {
            start(issuerListComponentExample)
        } else {
            start(issuerListComponentAdvancedFlowExample)
        }
    }
    
    internal func presentGenericPaymentComponent() {
        if componentsView.isUsingSession {
            start(genericPaymentComponentExample)
        } else {
            start(genericPaymentComponentAdvancedFlow)
        }
    }

    internal func presentGenericPaymentComponentWithUI() {
        start(genericPaymentComponentWithUIExample)
    }

    internal func presentApplePayComponent() {
        startApplePay(usesOwnApplePayButton: false)
    }

    /// Opens the Apple Pay sheet straight from the app's own Apple Pay button.
    internal func presentApplePayWithOwnButton() {
        startApplePay(usesOwnApplePayButton: true)
    }

    private func startApplePay(usesOwnApplePayButton: Bool) {
        if componentsView.isUsingSession {
            start(applePayComponentExample(usesOwnApplePayButton: usesOwnApplePayButton))
        } else {
            start(applePayComponentAdvancedFlowExample(usesOwnApplePayButton: usesOwnApplePayButton))
        }
    }
    
    internal func presentBlikComponent() {
        if componentsView.isUsingSession {
            start(blikExample)
        } else {
            start(blikAdvancedFlowExample)
        }
    }
    
    // MARK: - Actions

    internal func presentActions() {
        let viewModel = ActionsViewModel(presenter: self)
        let actionsViewController = UIHostingController(rootView: ActionsView(viewModel: viewModel))
        actionsViewController.title = "Actions"
        navigationController?.pushViewController(actionsViewController, animated: true)
    }
}

// MARK: - Presenter

extension ComponentsViewController: PresenterExampleProtocol {
    
    internal func presentAlert(with error: Error, retryHandler: (() -> Void)? = nil) {
        let alertController = UIAlertController(title: "Error", message: error.localizedDescription, preferredStyle: .alert)
        alertController.addAction(UIAlertAction(title: "OK", style: .cancel))

        if let retryHandler {
            alertController.addAction(UIAlertAction(title: "Retry", style: .default, handler: { _ in
                retryHandler()
            }))
        }

        present(viewController: alertController, completion: nil)
    }

    internal func presentAlert(withTitle title: String, message: String?) {
        let alertController = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alertController.addAction(UIAlertAction(title: "OK", style: .default))

        present(viewController: alertController, completion: nil)
    }
    
    internal func showLoadingIndicator() {
        navigationItem.rightBarButtonItem?.isEnabled = false
        componentsView.showsLoadingIndicator = true
    }
    
    internal func hideLoadingIndicator() {
        navigationItem.rightBarButtonItem?.isEnabled = true
        componentsView.showsLoadingIndicator = false
    }

    internal func present(viewController: UIViewController, completion: (() -> Void)?) {
        topPresenter.present(viewController, animated: true, completion: completion)
    }

    internal func dismiss(completion: (() -> Void)?) {
        dismiss(animated: true) { [weak self] in
            self?.performOncePresentedScreensAreRemoved(completion)
        }
        currentExample = nil
    }

    private func performOncePresentedScreensAreRemoved(_ action: (() -> Void)?) {
        guard presentedViewController != nil else {
            action?()
            return
        }

        // A stack of presented screens detaches its last screen one run loop turn after its dismissal completes.
        DispatchQueue.main.async {
            action?()
        }
    }
}

extension UIViewController {
    var topPresenter: UIViewController {
        var topController: UIViewController = self
        while let presenter = topController.presentedViewController {
            topController = presenter
        }
        return topController
    }
}

// MARK: - Configuration

extension ComponentsViewController {
    
    private func addConfigurationButton() {
        let image = UIImage(systemName: "gear")
        let settingsButton = UIBarButtonItem(
            image: image,
            style: .plain,
            target: self,
            action: #selector(onSettingsTap)
        )
        navigationItem.rightBarButtonItem = settingsButton
    }
    
    @objc private func onSettingsTap() {
        let configurationVC = UIHostingController(rootView: ConfigurationView(viewModel: getConfigurationVM()))
        configurationVC.isModalInPresentation = true
        present(configurationVC, animated: true, completion: nil)
    }
    
    private func getConfigurationVM() -> ConfigurationViewModel {
        ConfigurationViewModel(
            configuration: ConfigurationConstants.current,
            onDone: { [weak self] in self?.onConfigurationClosed($0) }
        )
    }
    
    private func onConfigurationClosed(_ configuration: DemoAppSettings) {
        ConfigurationConstants.current = configuration
        dismiss(completion: nil)
    }
    
}
