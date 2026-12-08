//
// Copyright (c) 2023 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import AdyenActions
import AdyenComponents

internal final class IssuerListComponentAdvancedFlowExample: InitialDataAdvancedFlowProtocol {

    // MARK: - Properties

    internal var issuerListComponent: PaymentComponent?

    internal weak var presenter: PresenterExampleProtocol?
    
    internal lazy var apiClient = ApiClientHelper.generateApiClient()
    
    internal var context: AdyenContext?
    
    // MARK: - Action Handling

    private lazy var actionComponent: CheckoutActionComponent = {
        guard let context else {
            fatalError("AdyenContext not initialized")
        }
        let handler = CheckoutActionComponent(
            context: context,
            configuration: CheckoutActionComponent.Configuration(
                theme: ConfigurationConstants.current.themeSettings.checkoutTheme
            )
        )
        handler.delegate = self
        handler.actionPresentationDelegate = self
        return handler
    }()

    // MARK: - Initializers

    internal init() {}

    internal func start() {
        presenter?.showLoadingIndicator()
        Task {
            do {
                context = try await makeExampleAdyenContext()
                requestPaymentMethods(order: nil) { [weak self] result in
                    guard let self else { return }

                    self.presenter?.hideLoadingIndicator()

                    switch result {
                    case let .success(paymentMethods):
                        self.presentComponent(with: paymentMethods)

                    case let .failure(error):
                        self.presentAlert(with: error)
                    }
                }
            } catch {
                self.presenter?.hideLoadingIndicator()
                self.presentAlert(with: error)
            }
        }
    }
    
    // MARK: - Presentation
    
    private func presentComponent(with paymentMethods: PaymentMethodsModel) {
        do {
            let component = try issuerListComponent(from: paymentMethods)
            let componentViewController = viewController(wrapping: component.viewController)
            presenter?.present(viewController: componentViewController, completion: nil)
            issuerListComponent = component
        } catch {
            self.presentAlert(with: error)
        }
    }
    
    private func issuerListComponent(from paymentMethods: PaymentMethodsModel) throws -> IssuerListComponent {
        guard let paymentMethod = paymentMethods.paymentMethod(ofType: IssuerListPaymentMethodModel.self) else {
            throw IntegrationError.paymentMethodNotAvailable(paymentMethod: IssuerListPaymentMethodModel.self)
        }
        
        guard let context else {
            fatalError("AdyenContext not initialized")
        }

        let component = IssuerListComponent(
            paymentMethod: paymentMethod,
            context: context,
            configuration: IssuerListConfiguration(
                theme: ConfigurationConstants.current.themeSettings.checkoutTheme
            )
        )
        component.delegate = self
        return component
    }

    // MARK: - Payment response handling

    private func paymentResponseHandler(result: Result<PaymentsResponse, Error>) {
        switch result {
        case let .success(response):
            if let action = response.action {
                actionComponent.handle(action)
            } else {
                finish(with: response)
            }
        case let .failure(error):
            finish(with: error)
        }
    }

    private func finish(with result: PaymentsResponse) {
        dismissAndShowAlert(result.isAccepted, result.resultCode.rawValue)
    }

    private func finish(with error: Error) {
        dismissAndShowAlert(false, error.localizedDescription)
    }
    
    private func presentAlert(with error: Error, retryHandler: (() -> Void)? = nil) {
        presenter?.presentAlert(with: error, retryHandler: retryHandler)
    }

    private func dismissAndShowAlert(_ success: Bool, _ message: String) {
        presenter?.dismiss {
            // Payment is processed. Add your code here.
            let title = success ? "Success" : "Error"
            self.presenter?.presentAlert(withTitle: title, message: message)
        }
    }

}

extension IssuerListComponentAdvancedFlowExample: PaymentComponentDelegate {

    internal func didSubmit(_ data: PaymentComponentData, from component: PaymentComponent) {
        let request = PaymentsRequest(data: data)
        apiClient.perform(request) { [weak self] result in
            self?.paymentResponseHandler(result: result)
        }
    }

    internal func didFail(with error: Error, from component: PaymentComponent) {
        finish(with: error)
    }

}

extension IssuerListComponentAdvancedFlowExample: ActionComponentDelegate {

    internal func didFail(with error: Error, from component: ActionComponent) {
        finish(with: error)
    }

    internal func didProvide(_ data: ActionComponentData, from component: ActionComponent) {
        let request = PaymentDetailsRequest(
            details: data.details,
            paymentData: data.paymentData,
            merchantAccount: ConfigurationConstants.current.merchantAccount
        )
        apiClient.perform(request) { [weak self] result in
            self?.paymentResponseHandler(result: result)
        }
    }
}

extension IssuerListComponentAdvancedFlowExample: ActionPresentationDelegate {
    internal func present(actionViewController: UIViewController, actionData: ActionData) {
        let wrappedViewController = viewController(wrapping: actionViewController)
        presenter?.present(viewController: wrappedViewController, completion: nil)
    }
}

private extension IssuerListComponentAdvancedFlowExample {
    
    private func viewController(wrapping viewController: UIViewController) -> UIViewController {
        let navigation = UINavigationController(rootViewController: viewController)
        viewController.navigationItem.leftBarButtonItem = .init(
            barButtonSystemItem: .cancel,
            target: self,
            action: #selector(cancelPressed)
        )
        return navigation
    }

    @objc private func cancelPressed() {
        issuerListComponent?.cancel()
        presenter?.dismiss(completion: nil)
    }
}
