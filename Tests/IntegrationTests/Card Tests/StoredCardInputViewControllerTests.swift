//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenCard
@testable import AdyenEncryption
@_spi(AdyenInternal) @testable import AdyenUI
import Combine
import Testing
import UIKit

@MainActor
struct StoredCardInputViewControllerTests {

    // MARK: - A: UI Display

    @Test
    func viewDidLoad_callsViewModelViewDidLoad() async {
        let (proxy, viewModel) = makeSUT()
        await proxy.load()
        #expect(viewModel.viewDidLoadCallsCount == 1)
    }

    @Test
    func viewDidLoad_configuresButtonFromViewModel() async throws {
        let submitTitle = "Pay €9.99"
        let (proxy, _) = makeSUT(submitButtonTitle: submitTitle)
        await proxy.load()

        #expect(try proxy.primaryButtonTitle == submitTitle)
    }

    @Test
    func viewDidLoad_setsIsModalInPresentation() async {
        let (proxy, _) = makeSUT()
        await proxy.load()
        #expect(proxy.viewController.isModalInPresentation)
    }

    // MARK: - B: Primary button tap

    @Test
    func primaryButtonTap_callsSubmit() async throws {
        let (proxy, viewModel) = makeSUT()
        await proxy.load()

        try proxy.tapPrimaryButton()

        // submit is dispatched inside a Task — yield to let it run
        for _ in 0..<10 {
            await Task.yield()
        }

        #expect(viewModel.submitCallsCount == 1)
    }

    // MARK: - C: View model callbacks → UI

    @Test
    func inProgressPublisher_updatesLoadingState() async throws {
        let inProgressSource = StoredCardInputInProgressSource()
        let (proxy, _) = makeSUT(inProgressPublisher: inProgressSource.$isInProgress)
        await proxy.load()

        let button = try proxy.primaryButton()
        let securityCodeItemView = try proxy.securityCodeItemView()
        #expect(!button.showsActivityIndicator)
        #expect(button.isEnabled)
        #expect(securityCodeItemView.isUserInteractionEnabled)

        inProgressSource.isInProgress = true
        await Task.yield()

        #expect(button.showsActivityIndicator)
        #expect(!button.isEnabled)
        #expect(!securityCodeItemView.isUserInteractionEnabled)

        inProgressSource.isInProgress = false
        await Task.yield()

        #expect(!button.showsActivityIndicator)
        #expect(button.isEnabled)
        #expect(securityCodeItemView.isUserInteractionEnabled)
    }

    @Test
    func onSecurityCodeValidationRequested_setsInvalidStateOnItem() async {
        let (proxy, viewModel) = makeSUT()
        await proxy.load()

        viewModel.onSecurityCodeValidationRequested?()

        if case .invalid = viewModel.securityCodeItem.validationState {
            // pass
        } else {
            Issue.record("Expected validationState to be .invalid after onSecurityCodeValidationRequested callback")
        }
    }

    @Test
    func viewDidLoad_assignsOnSecurityCodeValidationRequestedCallback() async {
        let (proxy, viewModel) = makeSUT()
        #expect(viewModel.onSecurityCodeValidationRequested == nil)

        await proxy.load()

        #expect(viewModel.onSecurityCodeValidationRequested != nil)
    }

    @Test
    func onViewDisappear_callsViewDidDisappear() async {
        let (proxy, viewModel) = makeSUT()
        await proxy.load()

        await proxy.dismissView()

        #expect(viewModel.viewDidDisappearCallsCount == 1)
    }

    // MARK: - D: Security code input behavior

    @Test
    func typingThreeCharactersInSecurityCode_resignsFirstResponder() async throws {
        let (proxy, _) = makeSUT()
        await proxy.load()

        let securityCodeView = try proxy.securityCodeItemView()
        #expect(securityCodeView.isFirstResponder)

        try proxy.enterCode("123")
        #expect(!securityCodeView.isFirstResponder)
    }

    /// The security code field takes focus as soon as the screen appears, so the keyboard is already up
    /// and the shopper can type without tapping the field first.
    @Test
    func onViewAppear_focusesSecurityCode() async throws {
        let (proxy, _) = makeSUT()

        await proxy.load()

        // The field takes focus on appearance so the shopper can type without tapping it first.
        #expect(try proxy.securityCodeItemView().isFirstResponder)
    }

    /// Coming back from a screen shown on top must not refocus the security code, so the keyboard stays down.
    @Test
    func onViewAppear_afterReturningFromScreenOnTop_doesNotRefocusSecurityCode() async throws {
        let (proxy, _) = makeSUT()
        await proxy.load()

        let securityCodeView = try proxy.securityCodeItemView()
        #expect(securityCodeView.isFirstResponder)
        securityCodeView.resignFirstResponder()

        await proxy.presentScreenOnTop()
        await proxy.dismissScreenOnTop()

        // UIKit may deliver the second viewDidAppear after the dismiss completion — wait for it.
        for _ in 0..<50 where proxy.viewDidAppearCount < 2 {
            try await Task.sleep(nanoseconds: 10000000)
        }
        #expect(proxy.viewDidAppearCount == 2)
        #expect(!securityCodeView.isFirstResponder)
    }

    // MARK: - Helpers

    private func makeSUT(
        submitButtonTitle: String = "Pay €1.00",
        inProgressPublisher: Published<Bool>.Publisher? = nil
    ) -> (proxy: StoredCardInputViewControllerProxy, viewModel: StoredCardInputViewModelProtocolMock) {
        let viewModel = StoredCardInputViewModelProtocolMock()
        viewModel.underlyingSubmitButtonTitle = submitButtonTitle
        viewModel.underlyingTheme = .default
        viewModel.underlyingInProgressPublisher = inProgressPublisher ?? StoredCardInputInProgressSource().$isInProgress
        viewModel.underlyingSecurityCodeItem = FormCardSecurityCodeItem()

        let viewController = ViewDidAppearCountingStoredCardInputViewController(viewModel: viewModel)
        return (StoredCardInputViewControllerProxy(viewController: viewController), viewModel)
    }
}

// MARK: - StoredCardInputViewControllerProxy

@MainActor
struct StoredCardInputViewControllerProxy {
    let viewController: StoredCardInputViewController

    private let window = UIWindow(frame: UIScreen.main.bounds)
    private let rootController = UIViewController()

    func load() async {
        window.rootViewController = rootController
        window.makeKeyAndVisible()
        await withCheckedContinuation { continuation in
            rootController.present(viewController, animated: false) {
                viewController.loadViewIfNeeded()
                continuation.resume()
            }
        }
    }

    var primaryButtonTitle: String {
        get throws {
            let button = try primaryButton()
            return try #require(button.title)
        }
    }

    func primaryButton() throws -> FormButton {
        try #require(
            viewController.view.findView(by: "primaryButton") as? FormButton,
            "Cannot find primaryButton"
        )
    }

    func securityCodeItemView() throws -> FormCardSecurityCodeItemView {
        try #require(
            viewController.view.findView(by: "securityCodeItemView") as? FormCardSecurityCodeItemView,
            "Cannot find securityCodeItemView"
        )
    }

    func enterCode(_ code: String) throws {
        let textField = try securityCodeItemView().textField
        code.forEach { textField.insertText(String($0)) }
        textField.sendActions(for: .editingChanged)
    }

    func tapPrimaryButton() throws {
        try primaryButton().sendActions(for: .touchUpInside)
    }

    func dismissView() async {
        await withCheckedContinuation { continuation in
            rootController.dismiss(animated: false) {
                continuation.resume()
            }
        }
    }

    func presentScreenOnTop() async {
        await withCheckedContinuation { continuation in
            let screenOnTop = UIViewController()
            // Full-screen so UIKit sends viewDidDisappear/viewDidAppear to the presenter.
            screenOnTop.modalPresentationStyle = .fullScreen
            viewController.present(screenOnTop, animated: false) {
                continuation.resume()
            }
        }
    }

    func dismissScreenOnTop() async {
        await withCheckedContinuation { continuation in
            viewController.dismiss(animated: false) {
                continuation.resume()
            }
        }
    }

    var viewDidAppearCount: Int {
        (viewController as? ViewDidAppearCountingStoredCardInputViewController)?.viewDidAppearCount ?? 0
    }
}

@MainActor
private final class ViewDidAppearCountingStoredCardInputViewController: StoredCardInputViewController {

    private(set) var viewDidAppearCount = 0

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        viewDidAppearCount += 1
    }
}

@MainActor
private final class StoredCardInputInProgressSource {
    @Published var isInProgress: Bool = false
}
