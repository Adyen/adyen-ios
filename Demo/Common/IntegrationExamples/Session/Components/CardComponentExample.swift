//
// Copyright (c) 2023 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import AdyenActions
import AdyenCard
import AdyenCheckout
import AdyenComponents

@MainActor
internal final class CardComponentExample: InitialDataFlowProtocol {

    // MARK: - Properties
    
    internal weak var presenter: PresenterExampleProtocol?

    private var checkout: Checkout?
    private var adyenComponent: CheckoutPaymentComponent?
    
    internal lazy var apiClient = ApiClientHelper.generateApiClient()
    
    // MARK: - Initializers

    internal init() {}

    internal func start() {
        startLoading()
        
        Task {
            do {
                let sessionResponse = try await requestSessionInitialInfo()
                let component = try await self.cardComponent(from: sessionResponse)
                self.adyenComponent = component
                hideLoading()
                present(component: component)
            } catch {
                hideLoading()
                handleError(error)
            }
        }
    }
    
    // MARK: - Presentation
    
    private func cardComponent(from sessionResponse: SessionResponse) async throws -> CheckoutPaymentComponent {
        let configuration = try CheckoutConfiguration(
            environment: ConfigurationConstants.componentsEnvironment,
            clientKey: ConfigurationConstants.clientKey,
            analyticsConfiguration: .init(
                isEnabled: ConfigurationConstants.current.analyticsSettings.isEnabled
            )
        ) {
            ConfigurationConstants.current.cardConfiguration
            AuthenticationConfiguration()
                .requestorAppURL(ConfigurationConstants.returnUrl)
        }
        .theme(ConfigurationConstants.current.themeSettings.checkoutTheme)
        
        let callbacks = CheckoutCallbacks(
            onComplete: { [weak self] result in
                self?.dismissAndShowAlert(
                    result.resultCode.isSuccess,
                    result.resultCode.rawValue
                )
            },
            onFailure: { [weak self] error in
                self?.dismissAndShowAlert(false, error.localizedDescription)
            }
        ) {
            CardCallbacks()
                .onBinChange { binValue in
                    print("Here is the bin \(binValue)")
                }
                .onBinLookup { data in
                    print("Bin lookup response \(data)")
                }
            if let addressCallbacks = ConfigurationConstants.current.addressCallbacks {
                addressCallbacks
            }
        }

        let checkout = try await Checkout.setup(
            with: sessionResponse,
            configuration: configuration,
            callbacks: callbacks
        )
        
        self.checkout = checkout
        
        guard let paymentMethod = checkout.paymentMethods.regular.first(where: { $0.type == .scheme }) else {
            throw CheckoutError(code: .paymentMethodFailure, message: "Payment method scheme is not available.")
        }

        return try checkout.createPaymentComponent(for: paymentMethod)
    }

    private func startLoading() {
        presenter?.showLoadingIndicator()
    }
    
    @MainActor
    private func handleError(_ error: Error) {
        presenter?.presentAlert(withTitle: "Error", message: error.localizedDescription)
    }
    
    @MainActor
    private func hideLoading() {
        presenter?.hideLoadingIndicator()
    }
    
    @MainActor
    private func present(component: CheckoutPaymentComponent) {
        presenter?.present(viewController: viewController(for: component), completion: nil)
    }
    
    private func dismissAndShowAlert(_ success: Bool, _ message: String) {
        presenter?.dismiss {
            // Payment is processed. Add your code here.
            let title = success ? "Success" : "Error"
            self.presenter?.presentAlert(withTitle: title, message: message)
        }
    }
}

private extension CardComponentExample {
    
    func viewController(for component: CheckoutPaymentComponent) -> UIViewController {
        let componentViewController = component.viewController
        let navigation = UINavigationController(rootViewController: componentViewController)
        componentViewController.navigationItem.leftBarButtonItem = .init(
            barButtonSystemItem: .cancel,
            target: self,
            action: #selector(cancelPressed)
        )
        return navigation
    }
    
    @objc private func cancelPressed() {
        // TODO: how to do component cancellation
//        cardComponent?.cancelIfNeeded()
        presenter?.dismiss(completion: nil)
    }
}
