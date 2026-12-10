//
// Copyright (c) 2025 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import AdyenUI
import Combine
import Foundation
import UIKit

internal class PaymentMethodListViewController: UIViewController {

    private enum Layout {
        static let headerViewBottomMargin: CGFloat = 32
        static let navigationTitleFadeDuration: TimeInterval = 0.2
    }

    // MARK: - UI Elements

    private lazy var scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        return scrollView
    }()
    
    private lazy var contentStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 24
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.isLayoutMarginsRelativeArrangement = true
        stackView.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16)
        return stackView
    }()
    
    private lazy var headerView: PaymentMethodListHeaderView = {
        let headerViewModel = PaymentMethodListHeaderViewModel(
            title: headerTitle,
            subtitle: viewModel.subtitle,
            applePayView: embedApplePayViewController(),
            theme: viewModel.theme
        )

        let view = PaymentMethodListHeaderView(viewModel: headerViewModel)
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private lazy var paymentMethodSectionsStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 32
        stackView.translatesAutoresizingMaskIntoConstraints = false
        return stackView
    }()
    
    // MARK: - Properties

    private let viewModel: PaymentMethodListViewModelProtocol
    private let headerTitle: String
    private var cancellables = Set<AnyCancellable>()
    
    private var theme: CheckoutTheme {
        viewModel.theme
    }

    // MARK: - Initializers

    internal init(
        viewModel: PaymentMethodListViewModelProtocol
    ) {
        self.viewModel = viewModel
        self.headerTitle = viewModel.headerTitle
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    internal required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - View lifecycle

    override internal func viewDidLoad() {
        super.viewDidLoad()
        viewModel.didLoad()
        isModalInPresentation = true
        setupNavigationItem()
        setupScrollView()
        setupHeaderView()
        setupPaymentMethodSectionsStackView()
        applyTheme()
        observeState()
    }

    // MARK: - Private

    private func setupScrollView() {
        scrollView.delegate = self
        view.addSubview(scrollView)
        scrollView.addSubview(contentStackView)
        
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),

            contentStackView.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentStackView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            contentStackView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            contentStackView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            contentStackView.widthAnchor.constraint(equalTo: scrollView.widthAnchor)
        ])
    }

    private func applyTheme() {
        view.backgroundColor = theme.colors.background
    }

    private func setupHeaderView() {
        contentStackView.addArrangedSubview(headerView)
        contentStackView.setCustomSpacing(Layout.headerViewBottomMargin, after: headerView)
    }

    /// Adds the Apple Pay component's screen as a child and returns its view for the header.
    private func embedApplePayViewController() -> UIView? {
        guard let applePayViewController = viewModel.applePayViewController else { return nil }

        addChild(applePayViewController)
        // The header already provides the margins.
        applePayViewController.viewRespectsSystemMinimumLayoutMargins = false
        applePayViewController.view.directionalLayoutMargins = .zero
        applePayViewController.didMove(toParent: self)
        return applePayViewController.view
    }

    private func setupPaymentMethodSectionsStackView() {
        contentStackView.addArrangedSubview(paymentMethodSectionsStackView)
    }

    private func setupNavigationItem() {
        navigationItem.largeTitleDisplayMode = .never
        // The title follows the scroll position, so it must not end up in the back button of the screens pushed from here.
        navigationItem.backButtonDisplayMode = .generic
        setupCancelButton()
    }

    private func setupCancelButton() {
        let cancelButton = UIBarButtonItem(
            barButtonSystemItem: .cancel,
            target: self,
            action: #selector(cancelTapped)
        )
        navigationItem.leftBarButtonItem = cancelButton
    }

    @objc private func cancelTapped() {
        viewModel.cancel()
    }

    /// Shows the header title in the navigation bar once it has scrolled out of view.
    private func updateNavigationTitle() {
        // The scroll view also reports scrolling during the first layout pass, before the header has a layout.
        guard let titleMaxY = headerView.titleMaxY else { return }

        let headerTitleMaxY = headerView.convert(CGPoint(x: 0, y: titleMaxY), to: scrollView).y
        let visibleTop = scrollView.contentOffset.y + scrollView.adjustedContentInset.top
        let title = visibleTop >= headerTitleMaxY ? headerTitle : nil
        guard navigationItem.title != title else { return }

        // The bar is shared with the other screens, so it isn't faded while a push or pop is animating it.
        if transitionCoordinator == nil {
            let fade = CATransition()
            fade.type = .fade
            fade.duration = Layout.navigationTitleFadeDuration
            navigationController?.navigationBar.layer.add(fade, forKey: nil)
        }
        navigationItem.title = title
    }

    private func observeState() {
        viewModel.statePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                switch state {
                case let .loaded(sections):
                    self?.reload(with: sections)
                case .idle:
                    break
                }
            }.store(in: &cancellables)
    }

    private func reload(with sections: [PaymentMethodSection]) {
        clearList()
        populateList(with: sections)
    }
    
    // MARK: - Payment Methods Stack View Management
    
    private func clearList() {
        paymentMethodSectionsStackView.arrangedSubviews.forEach { view in
            paymentMethodSectionsStackView.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
    }
    
    private func populateList(with sections: [PaymentMethodSection]) {
        sections.forEach { section in
            let sectionView = PaymentMethodSectionView(section: section)
            paymentMethodSectionsStackView.addArrangedSubview(sectionView)
        }
    }
}

// MARK: - UIScrollViewDelegate

extension PaymentMethodListViewController: UIScrollViewDelegate {

    internal func scrollViewDidScroll(_ scrollView: UIScrollView) {
        updateNavigationTitle()
    }
}
