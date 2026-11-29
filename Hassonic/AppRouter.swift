import SwiftUI

enum AppTab: Hashable {
    case connection
    case music
    case dashboard(String)

    /// An iPhone tab bar shows five tabs; past that, the fifth slot becomes
    /// More and everything from there on is listed inside it.
    static let visibleTabLimit = 5

    static func isInMore(tabIndex: Int, tabCount: Int) -> Bool {
        tabCount > visibleTabLimit && tabIndex >= visibleTabLimit - 1
    }
}

enum AppDestination: Hashable {
    case tab(AppTab)
    case musicPlayOn
}

/// Sheets opened from the app menu or the connection-failed screen.
enum AppSheet: String, Identifiable {
    case settings
    case about
    case assistant

    var id: String { rawValue }
}

@MainActor
final class AppRouter: ObservableObject {
    @Published var selectedTab: AppTab = .connection {
        didSet { rememberSelectedTab() }
    }
    @Published var musicShowPlayOn: Bool = false
    @Published var presentedSheet: AppSheet?
    @Published private(set) var assistantStartsRecording = false
    /// The rooms pushed on the first page, which is where their tiles are.
    /// Only the room you came in on: swiping to the next one pages within
    /// it (`visibleRoomID`) rather than pushing, so Back always goes Home.
    @Published var roomPath: [String] = [] {
        didSet {
            guard roomPath != oldValue else { return }
            visibleRoomID = roomPath.last
        }
    }
    /// The room on screen in the room pager, which may not be the one in
    /// `roomPath` once you've swiped.
    @Published var visibleRoomID: String?
    private var dashboardPageIDs: Set<String> = ["home", "security"]
    /// The rooms in the order their tiles are on Home, which is the order
    /// you swipe through them.
    private(set) var roomIDs: [String] = []
    private var roomPageIDs: Set<String> { Set(roomIDs) }
    /// The first tab, which carries the room tiles.
    private var roomsHostPageID: String?
    private var assistantEnabled = false

    func setAssistantEnabled(_ enabled: Bool) {
        assistantEnabled = enabled
        if !enabled, presentedSheet == .assistant { presentedSheet = nil }
    }

    func recordAssistantDirective() {
        guard assistantEnabled else { return }
        assistantStartsRecording = true
        presentedSheet = .assistant
    }

    /// Where the last tab picked is kept, so a relaunch or a reconnect lands
    /// back on it instead of the first page. Nil (tests) remembers nothing.
    private let lastTabStore: UserDefaults?
    private static let lastTabKey = StorageKeys.lastSelectedTab

    init(lastTabStore: UserDefaults? = nil) {
        self.lastTabStore = lastTabStore
    }

    func navigate(to destination: AppDestination) {
        switch destination {
        case .tab(let tab):
            selectedTab = tab
        case .musicPlayOn:
            selectedTab = .music
            musicShowPlayOn = true
        }
    }

    func setDashboardPages(_ pages: [DashboardPageConfiguration]) {
        let tabs = pages.filter { !$0.isRoom }
        roomIDs = pages.filter(\.isRoom).map(\.id)
        roomsHostPageID = tabs.first?.id
        let rooms = roomPageIDs
        roomPath.removeAll { !rooms.contains($0) }
        if let visibleRoomID, !rooms.contains(visibleRoomID) {
            self.visibleRoomID = roomPath.last
        }
        dashboardPageIDs = Set(tabs.map(\.id))
        if case .dashboard(let selectedPageID) = selectedTab,
           !dashboardPageIDs.contains(selectedPageID) {
            selectedTab = tabs.first.map { .dashboard($0.id) } ?? .music
        }
    }

    /// Opens a room: the first tab, with the room pushed on it. If a room
    /// is already open, the pager turns to this one instead of pushing
    /// another on top.
    func openRoom(_ roomID: String) {
        guard roomPageIDs.contains(roomID), let roomsHostPageID else { return }
        selectedTab = .dashboard(roomsHostPageID)
        if roomPath.isEmpty {
            roomPath = [roomID]
        } else {
            visibleRoomID = roomID
        }
    }

    /// The tab last picked, if it still exists; otherwise the first page.
    func selectConnectedLandingPage(from pages: [DashboardPageConfiguration]) {
        if let remembered = rememberedTab(), tab(remembered, existsIn: pages) {
            selectedTab = remembered
            return
        }
        selectedTab = pages.first.map { .dashboard($0.id) } ?? .music
    }

    /// `.connection` is only the selection before anything's loaded, so it's
    /// never a place to come back to.
    private func rememberSelectedTab() {
        guard let lastTabStore else { return }
        switch selectedTab {
        case .connection:
            return
        case .music:
            lastTabStore.set("music", forKey: Self.lastTabKey)
        case .dashboard(let pageID):
            lastTabStore.set("dashboard:\(pageID)", forKey: Self.lastTabKey)
        }
    }

    private func rememberedTab() -> AppTab? {
        guard let stored = lastTabStore?.string(forKey: Self.lastTabKey) else { return nil }
        if stored == "music" { return .music }
        if stored == "assistant" { return .music }
        if stored.hasPrefix("dashboard:") { return .dashboard(String(stored.dropFirst("dashboard:".count))) }
        return nil
    }

    private func tab(_ tab: AppTab, existsIn pages: [DashboardPageConfiguration]) -> Bool {
        switch tab {
        case .connection: return false
        case .music: return true
        case .dashboard(let pageID): return pages.contains { $0.id == pageID }
        }
    }

    /// This build's scheme and the original `hassonic`; see AppURLScheme.
    nonisolated static var schemes: Set<String> { AppURLScheme.accepted }

    func handle(url: URL) {
        guard let scheme = url.scheme?.lowercased(), Self.schemes.contains(scheme) else { return }
        let host = url.host ?? ""
        let subpath = url.pathComponents.filter { $0 != "/" }.first

        switch (host, subpath) {
        case ("assistant", _) where assistantEnabled:
            assistantStartsRecording = false
            presentedSheet = .assistant
        case ("music", "playon"):
            navigate(to: .musicPlayOn)
        case ("music", _):
            navigate(to: .tab(.music))
        case ("connection", _), ("settings", _):
            presentedSheet = .settings
        case ("about", _):
            presentedSheet = .about
        case let (roomID, _) where roomPageIDs.contains(roomID):
            openRoom(roomID)
        case let (pageID, _) where dashboardPageIDs.contains(pageID):
            navigate(to: .tab(.dashboard(pageID)))
        default:
            break
        }
    }
}
