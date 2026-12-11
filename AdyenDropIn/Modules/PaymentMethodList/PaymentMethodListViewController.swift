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
        static let contentHorizontalMargin: CGFloat = 16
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
        stackView.directionalLayoutMargins = NSDirectionalEdgeInsets(
            top: 0,
            leading: Layout.contentHorizontalMargin,
            bottom: 16,
            trailing: Layout.contentHorizontalMargin
        )
        return stackView
    }()
    
    private lazy var headerView: PaymentMethodListHeaderView = {
        let headerViewModel = PaymentMethodListHeaderViewModel(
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
    private var cancellables = Set<AnyCancellable>()
    
    private var theme: CheckoutTheme {
        viewModel.theme
    }

    // MARK: - Initializers

    internal init(
        viewModel: PaymentMethodListViewModelProtocol
    ) {
        self.viewModel = viewModel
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

    override internal func viewLayoutMarginsDidChange() {
        super.viewLayoutMarginsDidChange()
        alignLargeTitleWithContent()
    }

    // MARK: - Private

    private func setupScrollView() {
        view.addSubview(scrollView)
        scrollView.addSubview(contentStackView)
        
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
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
        navigationItem.title = viewModel.headerTitle
        navigationItem.largeTitleDisplayMode = .always
        navigationController?.navigationBar.prefersLargeTitles = true
        alignLargeTitleWithContent()
        // The title is the amount, so it must not end up in the back button of the screens pushed from here.
        navigationItem.backButtonDisplayMode = .generic
        setupCancelButton()
    }

    /// Indents the large title, which the bar places at the system margin, to line it up with the header subtitle and the item titles.
    private func alignLargeTitleWithContent() {
        guard let navigationBar = navigationController?.navigationBar else { return }

        let contentLeading = Layout.contentHorizontalMargin + PaymentMethodItemView.contentHorizontalInset
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.firstLineHeadIndent = max(0, contentLeading - systemMinimumLayoutMargins.leading)

        let standardAppearance = navigationBar.standardAppearance.copy()
        standardAppearance.largeTitleTextAttributes[.paragraphStyle] = paragraphStyle
        navigationItem.standardAppearance = standardAppearance

        // The bar only has a scroll edge appearance when the app sets one for all its navigation bars.
        if let scrollEdgeAppearance = navigationBar.scrollEdgeAppearance?.copy() {
            scrollEdgeAppearance.largeTitleTextAttributes[.paragraphStyle] = paragraphStyle
            navigationItem.scrollEdgeAppearance = scrollEdgeAppearance
        }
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
