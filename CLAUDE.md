```markdown
# CLAUDE.md

## Project Overview
- **Platform:** iOS 17+
- **Language:** Swift 6.0 (strict concurrency enabled)
- **Architecture:** MVVM+ (Observable ViewModels + Coordinators + Services)
- **UI Framework:** SwiftUI-first; UIKit only for components with no SwiftUI equivalent
- **Package Manager:** Swift Package Manager (SPM) exclusively
- **Minimum Deployment Target:** iOS 17.0

---

## Build & Run

```bash
# Open project (SPM resolves automatically)
open MyApp.xcodeproj

# CLI build — Debug
xcodebuild \
  -project MyApp.xcodeproj \
  -scheme MyApp \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro' \
  -configuration Debug \
  build

# CLI build — Release
xcodebuild \
  -project MyApp.xcodeproj \
  -scheme MyApp \
  -destination 'generic/platform=iOS' \
  -configuration Release \
  clean build

# Resolve SPM packages
xcodebuild -resolvePackageDependencies
```

---

## Project Structure

```
MyApp/
├── App/
│   ├── MyAppApp.swift                  # @main entry point, root DI container
│   ├── AppCoordinator.swift            # Root navigation coordinator
│   └── AppDelegate.swift              # Only if push notifications / SDKs require it
│
├── Features/                          # One folder per vertical feature slice
│   ├── Home/
│   │   ├── HomeView.swift
│   │   ├── HomeViewModel.swift
│   │   ├── HomeCoordinator.swift      # Feature-level navigation (if complex)
│   │   ├── Subviews/
│   │   │   ├── HomeFeedView.swift
│   │   │   └── HomeHeaderView.swift
│   │   └── Tests/
│   │       └── HomeViewModelTests.swift
│   ├── Profile/
│   │   ├── ProfileView.swift
│   │   ├── ProfileViewModel.swift
│   │   └── Tests/
│   ├── Settings/
│   └── Onboarding/
│
├── Services/                          # Stateless business logic & I/O abstractions
│   ├── Networking/
│   │   ├── APIClient.swift            # Protocol definition
│   │   ├── APIClient+Live.swift       # URLSession implementation
│   │   ├── APIClient+Mock.swift       # In-memory mock for tests & previews
│   │   ├── Endpoints/
│   │   │   ├── UserEndpoints.swift
│   │   │   └── FeedEndpoints.swift
│   │   └── Interceptors/
│   │       ├── AuthInterceptor.swift
│   │       └── RetryInterceptor.swift
│   ├── AuthService.swift
│   ├── AnalyticsService.swift
│   └── PersistenceService.swift
│
├── Models/
│   ├── Remote/                        # Codable DTOs — API response shapes
│   │   ├── UserDTO.swift
│   │   └── FeedItemDTO.swift
│   └── Domain/                        # App-internal models mapped from DTOs
│       ├── User.swift
│       └── FeedItem.swift
│
├── Navigation/
│   ├── AppCoordinator.swift           # Root coordinator
│   ├── CoordinatorProtocol.swift      # Shared navigation contract
│   └── NavigationRouter.swift        # @Observable path-based router
│
├── Common/
│   ├── Components/                    # Reusable SwiftUI views
│   │   ├── Buttons/
│   │   ├── Cards/
│   │   └── Loading/
│   ├── Extensions/
│   │   ├── View+Extensions.swift
│   │   ├── String+Extensions.swift
│   │   └── Date+Extensions.swift
│   ├── Modifiers/
│   │   ├── CardShadowModifier.swift
│   │   └── ShimmerModifier.swift
│   └── Theme/
│       ├── AppColors.swift
│       ├── AppTypography.swift
│       └── AppSpacing.swift
│
├── Resources/
│   ├── Assets.xcassets
│   ├── Localizable.xcstrings          # iOS 17+ string catalog format
│   └── Info.plist
│
├── Config/
│   ├── Debug.xcconfig.template        # Committed — placeholder values
│   ├── Debug.xcconfig                 # Gitignored — real secrets
│   ├── Staging.xcconfig.template
│   ├── Staging.xcconfig
│   ├── Release.xcconfig.template
│   └── Release.xcconfig
│
├── Scripts/
│   ├── lint.sh
│   ├── test.sh
│   └── check_coverage.sh
│
└── Tests/
    ├── UnitTests/
    │   ├── Features/
    │   └── Services/
    ├── SnapshotTests/
    │   └── Components/
    └── UITests/
        └── CriticalFlows/
```

> **Rule:** No `Storyboard`, `XIB`, or `Main.storyboard` files. Ever.
> **Rule:** Each feature folder is self-contained — View, ViewModel, and tests live together.
> **Rule:** Services are stateless. State lives exclusively in ViewModels or the NavigationRouter.

---

## Architecture — MVVM+

MVVM+ extends classic MVVM with:
1. **`@Observable` ViewModels** — Swift 5.9+ macro, no `ObservableObject`/`@Published`
2. **Coordinators** — own navigation and feature composition
3. **Services** — own I/O and side effects (injected via protocol, never instantiated in a ViewModel directly)
4. **DI Container** — single source of dependency construction at the app root

### Responsibilities

```
View          → Renders state. Forwards user actions to ViewModel. Zero logic.
ViewModel     → Holds state. Calls Services. Transforms domain models to view state.
Coordinator   → Owns NavigationPath. Decides which screen shows next.
Service       → Protocol-abstracted I/O (network, keychain, analytics, persistence).
Model         → Pure data. Codable + Equatable + Sendable. No behavior.
```

### ViewModel Pattern

```swift
// ✅ Canonical ViewModel — @Observable, @MainActor, no UIKit/SwiftUI imports
@Observable
@MainActor
final class HomeViewModel {

    // MARK: - State (read from View via direct property access)
    private(set) var feed: [FeedItem]   = []
    private(set) var isLoading: Bool    = false
    private(set) var errorMessage: String?

    // MARK: - Dependencies (injected, protocol-typed)
    private let apiClient: APIClientProtocol
    private let analyticsService: AnalyticsServiceProtocol

    init(
        apiClient: APIClientProtocol,
        analyticsService: AnalyticsServiceProtocol
    ) {
        self.apiClient = apiClient
        self.analyticsService = analyticsService
    }

    // MARK: - Intent methods (called by View)
    func onAppear() async {
        await loadFeed()
        analyticsService.track(.homeViewed)
    }

    func refreshTapped() async {
        await loadFeed()
    }

    func itemTapped(_ item: FeedItem) {
        analyticsService.track(.feedItemTapped(id: item.id))
    }

    // MARK: - Private
    private func loadFeed() async {
        isLoading = true
        errorMessage = nil
        do {
            feed = try await apiClient.fetchFeed()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
```

### View Pattern

```swift
// ✅ View is a pure renderer — all logic delegated to ViewModel
struct HomeView: View {

    @State private var viewModel: HomeViewModel  // @State owns @Observable

    // Navigation callback injected by Coordinator
    var onItemSelected: (FeedItem) -> Void

    var body: some View {
        Group {
            if viewModel.isLoading {
                LoadingView()
            } else if let error = viewModel.errorMessage {
                ErrorView(message: error, onRetry: { Task { await viewModel.refreshTapped() } })
            } else {
                feedList
            }
        }
        .navigationTitle("Home")
        .task { await viewModel.onAppear() }
        .refreshable { await viewModel.refreshTapped() }
    }

    private var feedList: some View {
        List(viewModel.feed) { item in
            FeedItemRow(item: item)
                .onTapGesture {
                    viewModel.itemTapped(item)
                    onItemSelected(item)
                }
        }
    }
}
```

### Coordinator Pattern

```swift
// ✅ Coordinator owns NavigationPath and constructs ViewModels with dependencies
@Observable
@MainActor
final class HomeCoordinator {

    var path = NavigationPath()

    private let container: DependencyContainer

    init(container: DependencyContainer) {
        self.container = container
    }

    // Factory — Coordinator builds the ViewModel, View doesn't know about DI
    func makeHomeView() -> HomeView {
        HomeView(
            viewModel: HomeViewModel(
                apiClient: container.apiClient,
                analyticsService: container.analyticsService
            ),
            onItemSelected: { [weak self] item in
                self?.navigateToDetail(item)
            }
        )
    }

    func navigateToDetail(_ item: FeedItem) {
        path.append(item)
    }

    func popToRoot() {
        path.removeLast(path.count)
    }
}

// Usage in View
struct HomeCoordinatorView: View {
    @State private var coordinator: HomeCoordinator

    var body: some View {
        NavigationStack(path: $coordinator.path) {
            coordinator.makeHomeView()
                .navigationDestination(for: FeedItem.self) { item in
                    coordinator.makeDetailView(item: item)
                }
        }
    }
}
```

### DI Container

```swift
// ✅ Constructed once at app root — never use singletons
@MainActor
final class DependencyContainer {

    // Services are created once and shared by reference
    let apiClient: APIClientProtocol
    let authService: AuthServiceProtocol
    let analyticsService: AnalyticsServiceProtocol
    let persistenceService: PersistenceServiceProtocol

    init(environment: AppEnvironment = .current) {
        self.apiClient          = LiveAPIClient(baseURL: environment.apiBaseURL)
        self.authService        = LiveAuthService(keychain: KeychainAccess.Keychain())
        self.analyticsService   = LiveAnalyticsService(key: environment.analyticsKey)
        self.persistenceService = SwiftDataPersistenceService()
    }

    // Test/Preview convenience
    static let mock = DependencyContainer(environment: .mock)
}

// App entry point
@main
struct MyAppApp: App {
    @State private var container = DependencyContainer()

    var body: some Scene {
        WindowGroup {
            AppCoordinatorView(container: container)
        }
    }
}
```

> ⚠️ **Do not use TCA within this project.** If a specific feature genuinely requires
> TCA-style exhaustive state machines (e.g., a multi-step form with complex side-effect
> orchestration), isolate it in its own SPM module and document the exception explicitly.

---

## SwiftUI Rules

```swift
// ✅ #Preview macro with injected mock ViewModel
#Preview {
    HomeView(
        viewModel: HomeViewModel(
            apiClient: APIClient.mock,
            analyticsService: AnalyticsService.mock
        ),
        onItemSelected: { _ in }
    )
}

// ✅ NavigationStack — never NavigationView
NavigationStack(path: $coordinator.path) { ... }

// ✅ @State owns @Observable ViewModels
struct HomeView: View {
    @State private var viewModel: HomeViewModel
}

// ✅ .task {} for async work tied to view lifecycle
.task { await viewModel.onAppear() }

// ✅ Custom ViewModifiers for repeated styling
.modifier(CardShadowModifier())

// ✅ @ViewBuilder for conditional composition without AnyView
@ViewBuilder
private var content: some View {
    if viewModel.isLoading { LoadingView() }
    else { FeedView(items: viewModel.feed) }
}

// ❌ Never use @EnvironmentObject — inject explicitly via init or Coordinator
// ❌ Never use @ObservedObject / @StateObject — replaced by @State + @Observable
// ❌ Never use ObservableObject / @Published — replaced by @Observable
// ❌ Never call Services or APIClient from a View directly
// ❌ Never use NavigationView
// ❌ Never use AnyView without a documented justification (disables diffing)
// ❌ Never use GeometryReader as a default layout tool
```

- Views are **pure renderers** — no business logic, no direct async calls
- `@State` for ephemeral local UI state only (e.g., `isShowingSheet`, `searchText`)
- All colors and fonts reference `Theme` constants — no hardcoded hex values or font names
- Support **Dynamic Type**, **Dark Mode**, and **Accessibility** by default:
  - Use `Font.custom(_:relativeTo:)` for custom fonts
  - All interactive elements have `.accessibilityLabel()`
  - Minimum tap target: `44×44pt`

---

## Code Conventions

### General
- `final class` for all ViewModels and Coordinators
- `struct` for all Models, ViewState types, and pure data containers
- All types crossing concurrency boundaries conform to `Sendable`
- `async/await` exclusively — no Combine for new code
- `@MainActor` on all ViewModels and Coordinators
- Explicit access control on every declaration (`private`, `internal`, `public`)
- Always attempt to make and use reusable components
- Always ignore the Musings file


### Naming
```swift
// Files
HomeView.swift                  // View
HomeViewModel.swift             // ViewModel
HomeCoordinator.swift           // Coordinator
APIClient+Live.swift            // Concrete service implementation
APIClient+Mock.swift            // Mock implementation
UserDTO.swift                   // Remote model
User.swift                      // Domain model

// Intent methods on ViewModel — always verb phrases from user's perspective
func onAppear() async { }
func refreshTapped() async { }
func submitButtonTapped() async { }
func searchQueryChanged(_ query: String) { }

// Avoid generic names
// ❌ func load() / func update() / func handle()
// ✅ func loadFeed() / func updateProfilePhoto() / func handleDeepLink()
```

### Formatting
- Enforced by **SwiftFormat** (`.swiftformat` in repo root)
- Enforced by **SwiftLint** (`.swiftlint.yml` in repo root)
- Line length: **120 characters**
- Trailing commas in multi-line collections: **enabled**
- `// MARK: -` sections required in files >100 lines:

```swift
// MARK: - State
// MARK: - Dependencies
// MARK: - Intent Methods
// MARK: - Private
```

### Swift 6 Concurrency
```swift
// ✅ ViewModels are @MainActor — no manual dispatch needed
@Observable @MainActor
final class ProfileViewModel {
    private(set) var user: User?

    func loadUser(id: User.ID) async {
        user = try? await apiClient.fetchUser(id)  // still on MainActor
    }
}

// ✅ Services are Sendable — safe to call across actors
protocol APIClientProtocol: Sendable {
    func fetchUser(id: User.ID) async throws -> User
}

// ✅ Domain models are Sendable value types
struct User: Codable, Equatable, Hashable, Sendable {
    let id: UUID
    let name: String
    let email: String
}

// ❌ Never use DispatchQueue.main.async — use @MainActor
// ❌ Never use @unchecked Sendable without a PR comment explaining why
// ❌ Never silence Swift 6 warnings with nonisolated(unsafe) without justification
```

---

## Networking

### Architecture
- All networking goes through `APIClientProtocol` — never call `URLSession` directly in a ViewModel or View
- `async throws` signatures everywhere — no completion handlers in new code
- DTOs (`Remote/`) are mapped to Domain models (`Domain/`) **at the service boundary**
- Interceptors handle auth token injection and retry logic transparently

```swift
// Protocol — testable contract
protocol APIClientProtocol: Sendable {
    func fetchFeed() async throws -> [FeedItem]
    func fetchUser(id: User.ID) async throws -> User
    func updateProfile(_ request: ProfileUpdateRequest) async throws -> User
}

// Live implementation
final class LiveAPIClient: APIClientProtocol {
    private let session: URLSession
    private let baseURL: URL
    private let decoder = JSONDecoder.api  // shared, configured instance

    init(baseURL: URL, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.session = session
    }

    func fetchFeed() async throws -> [FeedItem] {
        let request = URLRequest(url: baseURL.appending(path: "/feed"))
        let (data, response) = try await session.data(for: request)
        try response.validateHTTP()                          // throws APIError on 4xx/5xx
        let dtos = try decoder.decode([FeedItemDTO].self, from: data)
        return dtos.map(FeedItem.init)                      // DTO → Domain mapping
    }
}

// Mock — deterministic, zero network calls
final class MockAPIClient: APIClientProtocol {
    var feedResult: Result<[FeedItem], Error> = .success([.mock])
    var userResult: Result<User, Error>       = .success(.mock)

    func fetchFeed() async throws -> [FeedItem]            { try feedResult.get() }
    func fetchUser(id: User.ID) async throws -> User       { try userResult.get() }
    func updateProfile(_ r: ProfileUpdateRequest) async throws -> User { try userResult.get() }
}
```

### Error Handling
```swift
enum APIError: LocalizedError, Equatable {
    case unauthorized                   // 401 — coordinator triggers logout
    case forbidden                      // 403
    case notFound                       // 404
    case serverError(statusCode: Int)   // 5xx
    case decodingFailed(field: String)  // include context for debugging
    case networkUnavailable
    case timeout

    var errorDescription: String? {
        switch self {
        case .unauthorized:         return "Session expired. Please sign in again."
        case .networkUnavailable:   return "No internet connection."
        default:                    return "Something went wrong. Please try again."
        }
    }
}

// ✅ Explicit DecodingError mapping — never swallow with try?
extension JSONDecoder {
    static let api: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        d.dateDecodingStrategy = .iso8601
        return d
    }()
}
```

### Configuration
```swift
// Typed config — never access Bundle.infoDictionary in features
struct AppEnvironment {
    let apiBaseURL: URL
    let analyticsKey: String
    let isDebug: Bool

    static let current = AppEnvironment(
        apiBaseURL:    Bundle.main.configURL("API_BASE_URL"),
        analyticsKey:  Bundle.main.configString("ANALYTICS_KEY"),
        isDebug:       Bundle.main.configBool("IS_DEBUG")
    )

    static let mock = AppEnvironment(
        apiBaseURL:    URL(string: "https://mock.example.com")!,
        analyticsKey:  "mock-key",
        isDebug:       true
    )
}
```

---

## Testing

### Standards
- Unit test coverage: **≥80%** for `Features/` (ViewModels) and `Services/`
- All ViewModel async methods tested with controlled mock services
- Networking tested with `MockAPIClient` — no live network calls in tests
- Snapshot tests for all shared `Common/Components/` using `swift-snapshot-testing`
- UI tests for **critical flows only**: login, onboarding, checkout — not exhaustive

### Test Structure
```
Tests/
├── UnitTests/
│   ├── Features/
│   │   ├── HomeViewModelTests.swift
│   │   ├── ProfileViewModelTests.swift
│   │   └── SettingsViewModelTests.swift
│   └── Services/
│       ├── APIClientTests.swift       # URLProtocol mock
│       └── AuthServiceTests.swift
├── SnapshotTests/
│   └── Components/
│       ├── ButtonSnapshotTests.swift
│       └── CardSnapshotTests.swift
└── UITests/
    ├── LoginFlowUITests.swift
    └── OnboardingUITests.swift
```

### ViewModel Test Pattern
```swift
@MainActor
final class HomeViewModelTests: XCTestCase {

    // MARK: - Given
    private var mockAPIClient: MockAPIClient!
    private var mockAnalytics: MockAnalyticsService!
    private var sut: HomeViewModel!

    override func setUp() {
        super.setUp()
        mockAPIClient  = MockAPIClient()
        mockAnalytics  = MockAnalyticsService()
        sut = HomeViewModel(
            apiClient: mockAPIClient,
            analyticsService: mockAnalytics
        )
    }

    override func tearDown() {
        sut = nil
        super.tearDown()
    }

    // MARK: - Tests
    func testOnAppearLoadsFeed() async {
        // Given
        mockAPIClient.feedResult = .success([.mock, .mock])

        // When
        await sut.onAppear()

        // Then
        XCTAssertEqual(sut.feed.count, 2)
        XCTAssertFalse(sut.isLoading)
        XCTAssertNil(sut.errorMessage)
    }

    func testOnAppearSetsErrorOnFailure() async {
        // Given
        mockAPIClient.feedResult = .failure(APIError.networkUnavailable)

        // When
        await sut.onAppear()

        // Then
        XCTAssertTrue(sut.feed.isEmpty)
        XCTAssertNotNil(sut.errorMessage)
        XCTAssertFalse(sut.isLoading)
    }

    func testOnAppearTracksAnalyticsEvent() async {
        // When
        await sut.onAppear()

        // Then
        XCTAssertTrue(mockAnalytics.trackedEvents.contains(.homeViewed))
    }

    func testIsLoadingTrueWhileFetching() async {
        // Given — hang the network call
        mockAPIClient.fetchFeedDelay = .seconds(10)
        var loadingSnapshot = false

        // When
        let task = Task { await sut.onAppear() }
        await Task.yield()
        loadingSnapshot = sut.isLoading
        task.cancel()

        // Then
        XCTAssertTrue(loadingSnapshot)
    }
}
```

### Rules
- `// Given / When / Then` structure in every test
- No `sleep()` in tests — use injected clocks or `Task.yield()` for single-tick checks
- `sut` (System Under Test) naming convention for the subject
- Tests must be hermetic — no shared mutable state between test cases
- CI fails if coverage drops below 80% — enforced via `xccov`

---

## Dependencies (SPM Only)

```swift
// Package.swift
let package = Package(
    name: "MyApp",
    platforms: [.iOS(.v17)],
    dependencies: [

        // Image loading
        .package(url: "https://github.com/onevcat/Kingfisher", from: "8.0.0"),

        // Secure storage
        .package(url: "https://github.com/kishikawakatsumi/KeychainAccess", from: "4.2.0"),

        // Testing
        .package(url: "https://github.com/pointfreeco/swift-snapshot-testing", from: "1.17.0"),

        // Linting / Formatting (plugins — not linked into app target)
        .package(url: "https://github.com/nicklockwood/SwiftFormat", from: "0.54.0"),
        .package(url: "https://github.com/realm/SwiftLint", from: "0.57.0"),
    ]
)
```

> Notice: No TCA, no swift-dependencies, no Combine-based reactive libraries.
> MVVM+ with `@Observable` and `async/await` eliminates the need for them.

### Dependency Rules
- **Never add a dependency implementable in <50 lines of Swift**
- All new dependencies require: PR discussion + MIT/Apache 2.0 license check + binary size delta
- Swift 6 / `Sendable` compatibility required before adoption
- Audit full dependency tree quarterly: `swift package show-dependencies`
- **No CocoaPods. No Carthage.**

---

## Versioning & Releases

- Follows **Semantic Versioning 2.0.0** (`MAJOR.MINOR.PATCH`)
- Version defined in **one place only:**

```swift
// AppVersion.swift
enum AppVersion {
    static let current = "3.2.1"
    static let build   = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "0"
    static let full    = "\(current) (\(build))"
}
```

- `CHANGELOG.md` updated with every PR that changes user-facing behavior
- Branch strategy:
  - Feature work: `feature/home-feed-pagination`
  - Releases: `release/3.2.1` branched from `main`
  - Hotfixes: `hotfix/3.2.2` branched from the release tag
- Git tag on `main` after merge: `git tag -a 3.2.1 -m "Release 3.2.1"`
- Main branch is **always releasable**

---

## CI/CD (GitHub Actions)

```yaml
# .github/workflows/ci.yml
name: CI

on:
  pull_request:
    branches: [main, develop]
  push:
    branches: [main]

jobs:
  build-and-test:
    runs-on: macos-15

    steps:
      - uses: actions/checkout@v4

      - name: Select Xcode
        run: sudo xcode-select -s /Applications/Xcode_16.2.app

      - name: Resolve SPM Dependencies
        run: |
          xcodebuild -resolvePackageDependencies \
            -project MyApp.xcodeproj \
            -scheme MyApp

      - name: Build
        run: |
          xcodebuild build \
            -project MyApp.xcodeproj \
            -scheme MyApp \
            -destination 'platform=iOS Simulator,name=iPhone 16 Pro' \
            -configuration Debug \
            | xcpretty && exit ${PIPESTATUS[0]}

      - name: Unit Tests
        run: |
          xcodebuild test \
            -project MyApp.xcodeproj \
            -scheme MyAppTests \
            -destination 'platform=iOS Simulator,name=iPhone 16 Pro' \
            -enableCodeCoverage YES \
            | xcpretty && exit ${PIPESTATUS[0]}

      - name: Check Coverage Threshold
        run: bash Scripts/check_coverage.sh 80

      - name: SwiftLint
        run: swift run swiftlint lint --strict

      - name: SwiftFormat Check
        run: swift run swiftformat --lint .

  snapshot-tests:
    runs-on: macos-15
    needs: build-and-test

    steps:
      - uses: actions/checkout@v4

      - name: Run Snapshot Tests
        run: |
          xcodebuild test \
            -project MyApp.xcodeproj \
            -scheme MyAppSnapshotTests \
            -destination 'platform=iOS Simulator,name=iPhone 16 Pro' \
            | xcpretty && exit ${PIPESTATUS[0]}

  ui-tests:
    runs-on: macos-15
    needs: build-and-test
    if: github.ref == 'refs/heads/main'   # UI tests only on main merges

    steps:
      - uses: actions/checkout@v4

      - name: Run UI Tests
        run: |
          xcodebuild test \
            -project MyApp.xcodeproj \
            -scheme MyAppUITests \
            -destination 'platform=iOS Simulator,name=iPhone 16 Pro' \
            | xcpretty && exit ${PIPESTATUS[0]}
```

### CI Rules
- All PRs require passing `build-and-test` job before merge — no exceptions
- Snapshot failures require updated reference images committed in the same PR
- Secrets (API keys, certs, provisioning profiles) stored in GitHub Actions Secrets — never in repo
- UI tests run on `main` merges only — too slow for every PR

---

## Environment & Secrets

```
Config/
├── Debug.xcconfig.template      # Committed — shows required keys, fake values
├── Debug.xcconfig               # Gitignored — real dev secrets
├── Staging.xcconfig.template
├── Staging.xcconfig
├── Release.xcconfig.template
└── Release.xcconfig
```

```bash
# .gitignore — always present
Config/Debug.xcconfig
Config/Staging.xcconfig
Config/Release.xcconfig
- Make sure .DS_Store and xcuserdata/ are in project's .gitignore 
```

```swift
// Template shape (committed)
// Debug.xcconfig.template
API_BASE_URL = https://dev-api.example.com
ANALYTICS_KEY = your-analytics-key-here
IS_DEBUG = YES
```

---

## What NOT To Do

### Architecture
- ❌ Do not put business logic in Views — Views render; ViewModels decide
- ❌ Do not use `@EnvironmentObject` — inject dependencies via `init` or Coordinator
- ❌ Do not instantiate Services inside ViewModels — inject them via `init`
- ❌ Do not use `Singleton` pattern — all shared instances live in `DependencyContainer`
- ❌ Do not use `NotificationCenter` for cross-feature communication — use Coordinator callbacks or shared `@Observable` state
- ❌ Do not add TCA to this project — if a feature needs exhaustive state machines, build it as an isolated SPM module and document why

### SwiftUI
- ❌ Do not use `ObservableObject` / `@Published` / `@StateObject` / `@ObservedObject` — replaced entirely by `@Observable` + `@State`
- ❌ Do not use `NavigationView` — use `NavigationStack`
- ❌ Do not use `AnyView` without a documented reason in a code comment
- ❌ Do not use `GeometryReader` as a default layout solution
- ❌ Do not call `UIHostingController` as a SwiftUI workaround without an open ticket

### Concurrency
- ❌ Do not use `DispatchQueue` in new code — use `async/await` and `@MainActor`
- ❌ Do not use Combine for new reactive pipelines — use `AsyncStream` or `@Observable`
- ❌ Do not use `@unchecked Sendable` without a PR comment explaining why
- ❌ Do not silence Swift 6 concurrency warnings — fix them

### Data & Security
- ❌ Do not store sensitive data in `UserDefaults` — use `KeychainAccess`
- ❌ Do not hardcode API keys, tokens, or URLs 

*************
