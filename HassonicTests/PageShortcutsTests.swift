import XCTest
@testable import Hassonic

/// What Shortcuts, Siri and the app icon offer, and where they lead.
@MainActor
final class PageShortcutsTests: XCTestCase {

    private func page(_ id: String, room: Bool = false) -> DashboardPageConfiguration {
        DashboardPageConfiguration(id: id, title: id.capitalized, systemIcon: "house", sections: [], isRoom: room)
    }

    func testMusicThenTabsThenRooms() {
        let pages = AppPage.all(in: [page("home"), page("kitchen", room: true), page("remote")])
        XCTAssertEqual(pages.map(\.id), ["music", "home", "remote", "kitchen"])
        XCTAssertEqual(pages.last?.title, "Kitchen")
    }

    func testEachOpensItsLink() {
        XCTAssertEqual(AppPage.music.url, URL(string: "\(AppURLScheme.current)://music"))
        XCTAssertEqual(AppPage.all(in: [page("kitchen", room: true)]).last?.url, URL(string: "\(AppURLScheme.current)://kitchen"))
    }

    func testTheOpenPageActionHandsTheLinkToTheApp() async throws {
        let kitchen = AppPage(id: "kitchen", title: "Kitchen", systemIcon: "refrigerator")
        _ = try await OpenPageIntent(page: kitchen).perform()
        XCTAssertEqual(PendingLink.shared.url, kitchen.url)
        PendingLink.shared.url = nil
    }

    func testOnlyOurQuickActionsOpenLinks() {
        let ours = UIApplicationShortcutItem(type: PageShortcuts.quickActionType, localizedTitle: "Remote", localizedSubtitle: nil,
                                             icon: nil, userInfo: ["url": "hassonic://remote" as NSString])
        let other = UIApplicationShortcutItem(type: "something-else", localizedTitle: "X")
        XCTAssertEqual(PageShortcuts.url(for: ours), URL(string: "hassonic://remote"))
        XCTAssertNil(PageShortcuts.url(for: other))
    }

    /// A room link opens the room (pushed on the first tab), a tab link its tab.
    func testTheRouterOpensWhatTheyLinkTo() {
        let router = AppRouter()
        router.setDashboardPages([page("home"), page("remote"), page("kitchen", room: true)])
        router.handle(url: URL(string: "hassonic://kitchen")!)
        XCTAssertEqual(router.roomPath, ["kitchen"])
        router.handle(url: URL(string: "hassonic://remote")!)
        XCTAssertEqual(router.selectedTab, .dashboard("remote"))
    }

    func testEachTVAppIsASiriApp_namedForItsTV() {
        var tv = DashboardTVRemoteConfiguration.Device(kind: .samsung, remote: "remote.tv", mediaPlayer: "media_player.tv", power: "script.tv_power")
        tv.apps = [.init(name: "Netflix"), .init(name: "Xfinity", source: "HDMI")]
        let remote = DashboardTVRemoteConfiguration(title: "Family Room", tv: tv,
                                                    box: .init(kind: .xfinity, remote: "remote.xfinity"))
        let page = DashboardPageConfiguration(id: "remote", title: "Remote", systemIcon: "tv",
                                              sections: [DashboardSectionConfiguration(title: nil, cards: [.tvRemote(remote)])])

        let apps = TVAppEntity.all(in: [page])
        XCTAssertEqual(apps.map(\.name), ["Netflix", "Xfinity"])
        XCTAssertEqual(apps.map(\.tvName), ["Family Room TV", "Family Room TV"])
        XCTAssertEqual(apps.map(\.source), ["Netflix", "HDMI"])
        XCTAssertEqual(apps[0].actions, [.openApp(mediaPlayer: "media_player.tv", source: "Netflix", powerScript: "script.tv_power")])
    }

    func testATVAppThatsAKeySendsIt_andOldSavedAppsStillDecode() throws {
        var tv = DashboardTVRemoteConfiguration.Device(kind: .samsung, remote: "remote.tv", mediaPlayer: "media_player.tv", power: "script.tv_power")
        tv.apps = [.init(name: "Xfinity", source: "HDMI", key: "KEY_HDMI2")]
        let page = DashboardPageConfiguration(id: "remote", title: "Remote", systemIcon: "tv",
                                              sections: [DashboardSectionConfiguration(title: nil, cards: [.tvRemote(.init(title: "Family Room", tv: tv))])])
        let app = try XCTUnwrap(TVAppEntity.all(in: [page]).first)
        XCTAssertEqual(app.systemImage, "tv.inset.filled")
        XCTAssertEqual(app.actions, [.openAppKey(mediaPlayer: "media_player.tv", remote: "remote.tv", key: "KEY_HDMI2", powerScript: "script.tv_power")])
        let decoded = try JSONDecoder().decode(TVAppEntity.self, from: JSONEncoder().encode(app))
        XCTAssertEqual(decoded.actions, app.actions)

        // Saved by a build before keys: no key or remote.
        let old = #"{"id":"media_player.tv/Xfinity","name":"Xfinity","tvName":"Family Room TV","systemImage":"tv.inset.filled","mediaPlayer":"media_player.tv","source":"HDMI"}"#
        let saved = try JSONDecoder().decode(TVAppEntity.self, from: Data(old.utf8))
        XCTAssertEqual(saved.actions, [.openApp(mediaPlayer: "media_player.tv", source: "HDMI", powerScript: nil)])
    }

    func testATVAppThatsAScriptRunsIt() throws {
        var tv = DashboardTVRemoteConfiguration.Device(kind: .samsung, remote: "remote.tv", mediaPlayer: "media_player.tv", power: "script.tv_power")
        tv.apps = [.init(name: "Xfinity", source: "HDMI", script: "script.tv_hdmi1")]
        let page = DashboardPageConfiguration(id: "remote", title: "Remote", systemIcon: "tv",
                                              sections: [DashboardSectionConfiguration(title: nil, cards: [.tvRemote(.init(title: "Family Room", tv: tv))])])
        let app = try XCTUnwrap(TVAppEntity.all(in: [page]).first)
        XCTAssertEqual(app.systemImage, "tv.inset.filled")
        XCTAssertEqual(app.actions, [.openAppScript(mediaPlayer: "media_player.tv", script: "script.tv_hdmi1", powerScript: "script.tv_power")])
        let decoded = try JSONDecoder().decode(TVAppEntity.self, from: JSONEncoder().encode(app))
        XCTAssertEqual(decoded.actions, app.actions)
    }

    func testATVAppWithAnIdOpensIt() throws {
        var tv = DashboardTVRemoteConfiguration.Device(kind: .samsung, remote: "remote.tv", mediaPlayer: "media_player.tv", power: "script.tv_power")
        tv.apps = [.init(name: "HBO Max", appId: "3201601007230")]
        let page = DashboardPageConfiguration(id: "remote", title: "Remote", systemIcon: "tv",
                                              sections: [DashboardSectionConfiguration(title: nil, cards: [.tvRemote(.init(title: "Family Room", tv: tv))])])
        let app = try XCTUnwrap(TVAppEntity.all(in: [page]).first)
        XCTAssertEqual(app.actions, [.openAppId(mediaPlayer: "media_player.tv", appId: "3201601007230", powerScript: "script.tv_power")])
        let decoded = try JSONDecoder().decode(TVAppEntity.self, from: JSONEncoder().encode(app))
        XCTAssertEqual(decoded.actions, app.actions)
    }
}

