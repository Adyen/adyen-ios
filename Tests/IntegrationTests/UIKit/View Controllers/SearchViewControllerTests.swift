//
// Copyright (c) 2023 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@_spi(AdyenInternal) @testable import AdyenUI
import XCTest

class SearchViewControllerTests: XCTestCase {
    
    class DummyEmptyView: UIView, SearchResultsEmptyView {
        
        var searchTerm: String = ""
        
        init() {
            super.init(frame: .zero)
        }
        
        @available(*, unavailable)
        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }
    }
    
    struct DummyStyle: ViewStyle {
        var backgroundColor: UIColor = .clear
    }
    
    var sut: LoadingView!
    var viewController: SearchViewController!
    var emptyView: DummyEmptyView!
    
    override func run() {
        AdyenDependencyValues.runTestWithValues {
            $0.imageLoader = ImageLoaderMock()
        } perform: {
            super.run()
        }
    }
    
    override func setUp() {
        super.setUp()
        
        emptyView = DummyEmptyView()
    }
    
    // MARK: - ViewModel
    
    func test_viewModel_whenLoaded_shouldRequestInitialResults() {
        
        let handleViewDidLoadExpectation = expectation(description: "Result provider was called on handleViewDidLoad")
        
        let viewModel = SearchViewController.ViewModel(
            style: DummyStyle()
        ) { searchTerm, handler in
            DispatchQueue.main.async {
                handleViewDidLoadExpectation.fulfill()
                handler([])
            }
        }
        
        // handleViewDidLoad
        viewModel.handleViewDidLoad()
        wait(for: [handleViewDidLoadExpectation], timeout: 10)
        XCTAssertEqual(viewModel.interfaceState, .empty(searchTerm: ""))
    }
    
    func test_viewModel_whenResultsChange_shouldUpdateInterfaceState() {
        
        let resultsSearchTerm = "Results"
        let emptySearchTerm = "Empty"
        let resultItems = [ListItem(title: "Result")]
        
        let viewModel = SearchViewController.ViewModel(
            style: DummyStyle()
        ) { searchTerm, handler in
            DispatchQueue.main.async {
                if searchTerm == resultsSearchTerm {
                    handler(resultItems)
                } else {
                    handler([])
                }
            }
        }
        
        // Empty -> Loading -> Results
        XCTAssertEqual(viewModel.interfaceState, .empty(searchTerm: ""))
        viewModel.handleSearchTextDidChange(resultsSearchTerm)
        XCTAssertEqual(viewModel.interfaceState, .loading)
        wait(for: .milliseconds(300))
        XCTAssertEqual(viewModel.interfaceState, .showingResults(results: resultItems))
        
        // Results -> Loading -> Results
        viewModel.handleSearchTextDidChange(resultsSearchTerm)
        XCTAssertEqual(viewModel.interfaceState, .loading)
        wait(for: .milliseconds(300))
        XCTAssertEqual(viewModel.interfaceState, .showingResults(results: resultItems))
        
        // Results -> Loading -> Empty
        viewModel.handleSearchTextDidChange(emptySearchTerm)
        XCTAssertEqual(viewModel.interfaceState, .loading)
        wait(for: .milliseconds(300))
        XCTAssertEqual(viewModel.interfaceState, .empty(searchTerm: emptySearchTerm))
        
        // Empty -> Loading -> Empty
        viewModel.handleSearchTextDidChange(emptySearchTerm)
        XCTAssertEqual(viewModel.interfaceState, .loading)
        wait(for: .milliseconds(300))
        XCTAssertEqual(viewModel.interfaceState, .empty(searchTerm: emptySearchTerm))
    }
    
    // MARK: - SearchViewController
    
    func test_searchBar_whenTextChanges_shouldRequestMatchingResults() {
        
        let testSearchTerm = "This is a search"
        
        let expectation = expectation(description: "Result provider was called")
        var expectedLookups = ["", testSearchTerm]
        
        let viewModel = SearchViewController.ViewModel(
            style: DummyStyle()
        ) { searchTerm, handler in
            DispatchQueue.main.async {
                XCTAssertEqual(searchTerm, expectedLookups.first!)
                expectedLookups = Array(expectedLookups.dropFirst())
                
                handler([])
                
                if searchTerm == testSearchTerm {
                    expectation.fulfill()
                }
            }
        }
        
        let searchViewController = SearchViewController(
            viewModel: viewModel,
            emptyView: emptyView
        )
        
        // Allow setup in viewDidLoad
        searchViewController.loadViewIfNeeded()
        
        searchViewController.searchBar.delegate?.searchBar?(
            searchViewController.searchBar,
            textDidChange: testSearchTerm
        )
        
        wait(for: [expectation], timeout: 10)
        
        XCTAssertEqual(viewModel.interfaceState, .empty(searchTerm: testSearchTerm))
        XCTAssertTrue(expectedLookups.isEmpty)
    }
    
    func test_searchBar_whenVisibilityOmitted_shouldBeAddedToViewHierarchy() {
        let searchViewController = makeSearchViewController()

        searchViewController.loadViewIfNeeded()

        XCTAssertTrue(searchViewController.searchBar.isDescendant(of: searchViewController.view))
    }

    func test_content_whenSearchBarVisibleAndSpacingOmitted_shouldStartBelowSearchBar() {
        let searchViewController = makeSearchViewController()

        setupRootViewController(searchViewController)
        searchViewController.view.layoutIfNeeded()

        XCTAssertEqual(
            searchViewController.resultsListViewController.view.frame.minY,
            searchViewController.searchBar.frame.maxY,
            accuracy: 0.1
        )
    }

    func test_searchBar_whenHiddenAndFocusRequested_shouldNotBeAddedOrFocused() {
        let searchViewController = makeSearchViewController(
            shouldShowSearchBar: false,
            shouldFocusSearchBarOnAppearance: true
        )

        setupRootViewController(searchViewController)

        XCTAssertFalse(searchViewController.searchBar.isDescendant(of: searchViewController.view))
        XCTAssertFalse(searchViewController.searchBar.isFirstResponder)
    }

    func test_content_whenSearchBarHiddenAndHeaderAbsent_shouldStartAtTopMargin() {
        let searchViewController = makeSearchViewController(shouldShowSearchBar: false)

        setupRootViewController(searchViewController)
        searchViewController.view.layoutIfNeeded()

        let expectedMinY = searchViewController.view.layoutMarginsGuide.layoutFrame.minY

        XCTAssertEqual(
            searchViewController.resultsListViewController.view.frame.minY,
            expectedMinY,
            accuracy: 0.1
        )
        XCTAssertEqual(searchViewController.emptyView.frame.minY, expectedMinY, accuracy: 0.1)
        XCTAssertEqual(searchViewController.loadingView.frame.minY, expectedMinY, accuracy: 0.1)
    }

    func test_content_whenSearchBarHiddenAndHeaderPresent_shouldStartBelowHeader() {
        let headerView = UIView()
        headerView.heightAnchor.constraint(equalToConstant: 40).isActive = true
        let searchViewController = makeSearchViewController(
            headerView: headerView,
            shouldShowSearchBar: false
        )

        setupRootViewController(searchViewController)
        searchViewController.view.layoutIfNeeded()

        let expectedMinY = headerView.frame.maxY + 24

        XCTAssertEqual(
            searchViewController.resultsListViewController.view.frame.minY,
            expectedMinY,
            accuracy: 0.1
        )
        XCTAssertEqual(searchViewController.emptyView.frame.minY, expectedMinY, accuracy: 0.1)
        XCTAssertEqual(searchViewController.loadingView.frame.minY, expectedMinY, accuracy: 0.1)
    }

    func test_footer_whenAbsent_shouldLetResultsReachTheBottom() {
        let searchViewController = makeSearchViewController()

        setupRootViewController(searchViewController)
        searchViewController.view.layoutIfNeeded()

        XCTAssertEqual(
            searchViewController.resultsListViewController.view.frame.maxY,
            searchViewController.view.bounds.maxY,
            accuracy: 0.1
        )
    }

    func test_footer_whenPresent_shouldBePinnedAboveSafeAreaBelowResults() throws {
        let footerView = UIView()
        footerView.heightAnchor.constraint(equalToConstant: 52).isActive = true
        let searchViewController = makeSearchViewController(footerView: footerView)

        setupRootViewController(searchViewController)
        searchViewController.view.layoutIfNeeded()

        let view = try XCTUnwrap(searchViewController.view)
        XCTAssertTrue(footerView.isDescendant(of: view))
        XCTAssertEqual(footerView.frame.maxY, view.safeAreaLayoutGuide.layoutFrame.maxY - 16, accuracy: 0.1)
        XCTAssertEqual(footerView.frame.minX, view.layoutMarginsGuide.layoutFrame.minX, accuracy: 0.1)
        XCTAssertEqual(footerView.frame.maxX, view.layoutMarginsGuide.layoutFrame.maxX, accuracy: 0.1)
        XCTAssertEqual(
            searchViewController.resultsListViewController.view.frame.maxY,
            footerView.frame.minY - 16,
            accuracy: 0.1
        )
    }

    func test_searchController_whenTextIsCleared_shouldRequestAllResults() throws {
        var lookups: [String] = []
        let searchViewController = makeNavigationBarSearchViewController { lookups.append($0) }
        searchViewController.loadViewIfNeeded()
        let searchController = try XCTUnwrap(searchViewController.navigationItem.searchController)
        searchController.searchBar.text = "term"
        searchController.searchResultsUpdater?.updateSearchResults(for: searchController)

        searchController.searchBar.text = ""
        searchController.searchResultsUpdater?.updateSearchResults(for: searchController)

        XCTAssertEqual(lookups, ["", "term", ""])
    }

    func test_searchController_whenTextChanges_shouldRequestResultsOnce() throws {
        var lookups: [String] = []
        let searchViewController = makeNavigationBarSearchViewController { lookups.append($0) }
        searchViewController.loadViewIfNeeded()
        let searchController = try XCTUnwrap(searchViewController.navigationItem.searchController)

        searchController.searchBar.text = "term"
        searchViewController.searchBar(searchController.searchBar, textDidChange: "term")
        searchController.searchResultsUpdater?.updateSearchResults(for: searchController)

        XCTAssertEqual(lookups, ["", "term"])
    }

    func test_navigationBarSearchLayout_withoutSearchBar_shouldSpaceHeaderBelowTitleAndAboveResults() throws {
        try assertNavigationBarSearchHeaderSpacing(shouldShowSearchBar: false, expectedTopSpacing: 12)
    }

    func test_navigationBarSearchLayout_withSearchBar_shouldOnlyKeepNavigationBarSpacingAboveHeader() throws {
        try assertNavigationBarSearchHeaderSpacing(shouldShowSearchBar: true, expectedTopSpacing: 0)
    }

    private func assertNavigationBarSearchHeaderSpacing(shouldShowSearchBar: Bool, expectedTopSpacing: CGFloat) throws {
        let headerView = UIView()
        headerView.heightAnchor.constraint(equalToConstant: 22).isActive = true
        let viewModel = SearchViewController.ViewModel(
            style: DummyStyle(),
            shouldShowSearchBar: shouldShowSearchBar
        ) { _, handler in
            handler([ListItem(title: "Result")])
        }
        let searchViewController = SearchViewController(
            viewModel: viewModel,
            emptyView: emptyView,
            headerView: headerView,
            usesNavigationBarSearchLayout: true
        )
        setupRootViewController(UINavigationController(rootViewController: searchViewController))
        let tableView: UITableView = searchViewController.resultsListViewController.tableView
        tableView.layoutIfNeeded()

        let headerFrame = headerView.convert(headerView.bounds, to: tableView)
        let firstCell = try XCTUnwrap(tableView.cellForRow(at: IndexPath(row: 0, section: 0)))
        XCTAssertEqual(headerFrame.minY, expectedTopSpacing, accuracy: 0.1)
        XCTAssertEqual(firstCell.frame.minY - headerFrame.maxY, 24, accuracy: 0.1)
    }

    func test_endSearch_shouldResignSearchFieldAndDeactivateSearchKeepingResults() throws {
        var lookups: [String] = []
        let searchViewController = makeNavigationBarSearchViewController { lookups.append($0) }
        setupRootViewController(UINavigationController(rootViewController: searchViewController))
        let searchController = try XCTUnwrap(searchViewController.navigationItem.searchController)
        searchController.isActive = true
        searchController.searchBar.becomeFirstResponder()
        wait(until: { searchController.searchBar.isFirstResponder }, timeout: 5)
        searchController.searchBar.text = "term"
        searchViewController.searchBar(searchController.searchBar, textDidChange: "term")

        searchViewController.endSearch()

        wait(until: { !searchController.isActive }, timeout: 5)
        XCTAssertFalse(searchController.searchBar.isFirstResponder)
        XCTAssertEqual(searchController.searchBar.text, "term")
        XCTAssertEqual(lookups, ["", "term"])
    }

    func test_endSearch_whenSearchIsPresented_shouldCompleteOnceItIsDismissed() throws {
        let searchViewController = makeNavigationBarSearchViewController { _ in }
        setupRootViewController(UINavigationController(rootViewController: searchViewController))
        let searchController = try XCTUnwrap(searchViewController.navigationItem.searchController)
        searchController.isActive = true
        wait(until: { searchController.presentingViewController != nil && !searchController.isBeingPresented }, timeout: 5)
        var isSearchPresentedOnCompletion: Bool?

        searchViewController.endSearch { isSearchPresentedOnCompletion = searchController.presentingViewController != nil }

        wait(until: { isSearchPresentedOnCompletion != nil }, timeout: 5)
        XCTAssertEqual(isSearchPresentedOnCompletion, false)
    }

    func test_endSearch_whenSearchIsNotPresented_shouldCompleteImmediately() {
        let searchViewController = makeNavigationBarSearchViewController { _ in }
        searchViewController.loadViewIfNeeded()
        var isCompleted = false

        searchViewController.endSearch { isCompleted = true }

        XCTAssertTrue(isCompleted)
    }

    func test_navigationBar_whenAppearing_shouldHideHairlineWithoutChangingTheSharedBar() throws {
        let titleFont = UIFont.systemFont(ofSize: 21, weight: .heavy)
        let barAppearance = UINavigationBarAppearance()
        barAppearance.configureWithDefaultBackground()
        barAppearance.titleTextAttributes = [.font: titleFont]

        let searchViewController = makeSearchViewController()
        let navigationController = UINavigationController(rootViewController: searchViewController)
        navigationController.navigationBar.standardAppearance = barAppearance

        setupRootViewController(navigationController)

        let navigationBar = navigationController.navigationBar
        XCTAssertEqual(navigationBar.standardAppearance.titleTextAttributes[.font] as? UIFont, titleFont)
        XCTAssertNil(navigationBar.scrollEdgeAppearance)

        let navigationItem = searchViewController.navigationItem
        let standardAppearance = try XCTUnwrap(navigationItem.standardAppearance)
        let scrollEdgeAppearance = try XCTUnwrap(navigationItem.scrollEdgeAppearance)
        for appearance in [standardAppearance, scrollEdgeAppearance] {
            XCTAssertEqual(appearance.shadowColor?.cgColor.alpha ?? 0, 0)
            XCTAssertEqual(appearance.titleTextAttributes[.font] as? UIFont, titleFont)
        }
    }

    func test_interfaceState_whenEmpty_shouldShowEmptyView() {
        
        // Given
        let testSearchTerm = "This is a search"
        
        let viewModel = SearchViewController.ViewModel(
            style: DummyStyle()
        ) { searchTerm, handler in
            handler([])
        }
        
        let searchViewController = SearchViewController(
            viewModel: viewModel,
            emptyView: emptyView
        )
        
        searchViewController.loadViewIfNeeded()
        
        // When
        viewModel.interfaceState = .empty(searchTerm: testSearchTerm)
        
        // Then
        XCTAssertTrue(searchViewController.loadingView.isHidden)
        XCTAssertTrue(searchViewController.resultsListViewController.view.isHidden)
        XCTAssertFalse(searchViewController.emptyView.isHidden)
        XCTAssertEqual(searchViewController.emptyView.searchTerm, testSearchTerm)
    }
    
    func test_interfaceState_whenLoading_shouldShowLoadingView() {
        
        // Given
        let viewModel = SearchViewController.ViewModel(
            style: DummyStyle()
        ) { searchTerm, handler in
            handler([])
        }
        
        let searchViewController = SearchViewController(
            viewModel: viewModel,
            emptyView: emptyView
        )
        
        searchViewController.loadViewIfNeeded()
        
        // When
        viewModel.interfaceState = .loading
        
        // Then
        XCTAssertFalse(searchViewController.loadingView.isHidden)
        XCTAssertTrue(searchViewController.resultsListViewController.view.isHidden)
        XCTAssertTrue(searchViewController.emptyView.isHidden)
    }
    
    func test_interfaceState_whenShowingResults_shouldShowResultsList() {
        
        // Given
        let resultItems = [
            ListItem(title: "First result"),
            ListItem(title: "Second result")
        ]
        
        let viewModel = SearchViewController.ViewModel(
            style: DummyStyle()
        ) { searchTerm, handler in
            handler([])
        }
        
        let searchViewController = SearchViewController(
            viewModel: viewModel,
            emptyView: emptyView
        )
        
        searchViewController.loadViewIfNeeded()
        
        // When
        viewModel.interfaceState = .showingResults(results: resultItems)
        
        // Then
        XCTAssertTrue(searchViewController.loadingView.isHidden)
        XCTAssertFalse(searchViewController.resultsListViewController.view.isHidden)
        XCTAssertEqual(searchViewController.resultsListViewController.sections.count, 1)
        XCTAssertEqual(searchViewController.resultsListViewController.sections.first?.items, resultItems)
        XCTAssertTrue(searchViewController.emptyView.isHidden)
    }
    
    func test_emptyView_whenKeyboardFrameChanges_shouldUpdateBottomConstraint() throws {
        let viewModel = SearchViewController.ViewModel(
            style: DummyStyle()
        ) { _, handler in
            handler([])
        }
        
        let searchViewController = SearchViewController(
            viewModel: viewModel,
            emptyView: emptyView
        )
        
        searchViewController.loadViewIfNeeded()
        
        let bottomConstraint = try emptyViewBottomConstraint(from: searchViewController)
        postKeyboardFrameChange(to: makeKeyboardFrame(withHeight: 100))
        
        wait(
            until: { abs(bottomConstraint.constant + 100) < 0.1 },
            timeout: 1.0,
            file: #file,
            line: #line
        )
        
        XCTAssertEqual(bottomConstraint.constant, -100, accuracy: 0.1)
    }
}

extension SearchViewControllerTests {

    func test_footer_whenKeyboardFrameChanges_shouldMoveAboveKeyboard() throws {
        let footerView = UIView()
        let searchViewController = makeSearchViewController(footerView: footerView)
        searchViewController.loadViewIfNeeded()

        let bottomConstraint = try XCTUnwrap(searchViewController.view.constraints.first {
            ($0.firstItem as AnyObject?) === footerView && $0.firstAttribute == .bottom
        })
        XCTAssertEqual(bottomConstraint.constant, -16, accuracy: 0.1)

        postKeyboardFrameChange(to: makeKeyboardFrame(withHeight: 100))

        wait(until: { abs(bottomConstraint.constant + 116) < 0.1 }, timeout: 1.0, file: #file, line: #line)
        XCTAssertEqual(bottomConstraint.constant, -116, accuracy: 0.1)
    }

    func test_searchBar_whenFocusRequested_shouldFocusOnceAppearanceTransitionEnds() {
        let searchViewController = makeSearchViewController(shouldFocusSearchBarOnAppearance: true)
        let containerViewController = ManualAppearanceContainerViewController()
        setupRootViewController(containerViewController)

        containerViewController.addChild(searchViewController)
        searchViewController.beginAppearanceTransition(true, animated: true)
        searchViewController.view.frame = containerViewController.view.bounds
        containerViewController.view.addSubview(searchViewController.view)
        searchViewController.didMove(toParent: containerViewController)
        wait(for: .milliseconds(100))

        XCTAssertFalse(searchViewController.searchBar.isFirstResponder)

        searchViewController.endAppearanceTransition()

        wait(until: { searchViewController.searchBar.isFirstResponder }, timeout: 1)
    }
}

private extension SearchViewControllerTests {
    
    func makeSearchViewController(
        headerView: UIView? = nil,
        footerView: UIView? = nil,
        shouldShowSearchBar: Bool = true,
        shouldFocusSearchBarOnAppearance: Bool = false
    ) -> SearchViewController {
        let viewModel = SearchViewController.ViewModel(
            localizationParameters: nil,
            style: DummyStyle(),
            searchBarPlaceholder: nil,
            shouldShowSearchBar: shouldShowSearchBar,
            shouldFocusSearchBarOnAppearance: shouldFocusSearchBarOnAppearance
        ) { _, handler in
            handler([ListItem(title: "Result")])
        }

        return SearchViewController(
            viewModel: viewModel,
            emptyView: emptyView,
            headerView: headerView,
            footerView: footerView
        )
    }

    func makeNavigationBarSearchViewController(onLookup: @escaping (String) -> Void) -> SearchViewController {
        let viewModel = SearchViewController.ViewModel(style: DummyStyle()) { searchTerm, handler in
            onLookup(searchTerm)
            handler([ListItem(title: "Result")])
        }
        return SearchViewController(viewModel: viewModel, emptyView: emptyView, usesNavigationBarSearchLayout: true)
    }

    func emptyViewBottomConstraint(
        from searchViewController: SearchViewController,
        file: StaticString = #file,
        line: UInt = #line
    ) throws -> NSLayoutConstraint {
        try XCTUnwrap(
            searchViewController.view.constraints.first(where: {
                ($0.firstItem as AnyObject?) === searchViewController.emptyView
                    && $0.firstAttribute == .bottom
                    && ($0.secondItem as AnyObject?) === searchViewController.view
                    && $0.secondAttribute == .bottom
            }),
            file: file,
            line: line
        )
    }
    
    func makeKeyboardFrame(withHeight height: CGFloat) -> CGRect {
        CGRect(
            x: UIScreen.main.bounds.minX,
            y: UIScreen.main.bounds.maxY - height,
            width: UIScreen.main.bounds.width,
            height: height
        )
    }
    
    func postKeyboardFrameChange(to frame: CGRect) {
        NotificationCenter.default.post(
            name: UIResponder.keyboardWillChangeFrameNotification,
            object: nil,
            userInfo: [
                UIResponder.keyboardFrameEndUserInfoKey: frame,
                UIResponder.keyboardAnimationDurationUserInfoKey: 0.25,
                UIResponder.keyboardAnimationCurveUserInfoKey: UIView.AnimationCurve.easeInOut.rawValue
            ]
        )
    }
}

/// Lets a test start and end the appearance transition of its child itself, like an animated push does.
private final class ManualAppearanceContainerViewController: UIViewController {
    override var shouldAutomaticallyForwardAppearanceMethods: Bool {
        false
    }
}
