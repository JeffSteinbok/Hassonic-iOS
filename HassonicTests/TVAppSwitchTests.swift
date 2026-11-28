import XCTest
@testable import Hassonic

/// A tapped TV app tile: pending until the TV reports it, then confirmed,
/// cancelled, quietly expired or "Didn't switch".
@MainActor
final class TVAppSwitchTests: XCTestCase {

    private let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    private func card() throws -> DashboardTVRemoteConfiguration {
        let config = try AppConfigurationParser.parse("""
        version: 1
        pages:
          - id: remote
            title: Remote
            system_icon: tv
            sections:
              - cards:
                  - type: tv_remote
                    box_sources: [Comcast]
                    tv:
                      kind: samsung
                      remote: remote.tv
                      mediaPlayer: media_player.tv
                      power: script.tv_power
                      apps:
                        - { name: Netflix }
                        - { name: Xfinity, source: HDMI, script: script.tv_hdmi1 }
                        - { name: Prime Video }
                        - { name: HBO Max, appId: "3202301029760" }
                        - { name: Hulu }
                    box: { kind: xfinity, remote: remote.xfinity }
        """)
        guard case .tvRemote(let remote) = config.pages[0].sections[0].cards[0] else {
            XCTFail("expected a tv_remote card")
            throw CancellationError()
        }
        return remote
    }

    private func app(_ name: String, _ card: DashboardTVRemoteConfiguration) throws -> DashboardTVRemoteConfiguration.TVApp {
        try XCTUnwrap(card.tvApp(named: name))
    }

    private typealias TV = TVAppSwitch.TVState

    // MARK: Pending and confirmed

    func testTapMarksTheTilePendingAndKeepsTheOldHighlight() throws {
        let card = try card()
        var sw = TVAppSwitch()
        sw.tap(try app("Prime Video", card), in: card, tv: TV(source: "Netflix", updated: "a"), now: t0)
        XCTAssertTrue(sw.isPending("Prime Video"))
        XCTAssertFalse(sw.isPending("Netflix"))
        // Netflix stays lit, whatever the TV says on the way.
        XCTAssertEqual(sw.current(live: "Xfinity"), "Netflix")
        XCTAssertEqual(sw.current(live: nil), "Netflix")
        XCTAssertEqual(sw.nextDeadline, t0 + TVAppSwitch.timeout)
    }

    func testConfirmsOnTheAppsSource() throws {
        let card = try card()
        var sw = TVAppSwitch()
        sw.tap(try app("Prime Video", card), in: card, tv: TV(source: "Netflix"), now: t0)
        XCTAssertNil(sw.observe(TV(source: "TV/HDMI", updated: "b"), in: card, now: t0 + 2))
        XCTAssertEqual(sw.observe(TV(source: "prime video", updated: "c"), in: card, now: t0 + 5), .confirmed("Prime Video"))
        XCTAssertNil(sw.pending)
        XCTAssertNil(sw.failed)
        XCTAssertEqual(sw.current(live: "Prime Video"), "Prime Video")
    }

    func testConfirmsOnTheAppIdWhenTheSourceIsWrong() throws {
        let card = try card()
        var sw = TVAppSwitch()
        sw.tap(try app("HBO Max", card), in: card, tv: TV(source: "Netflix"), now: t0)
        // Samsung reports HBO Max as TV/HDMI, but the app ID is right.
        XCTAssertEqual(sw.observe(TV(source: "TV/HDMI", appId: "3202301029760"), in: card, now: t0 + 6),
                       .confirmed("HBO Max"))
    }

    func testBoxTileConfirmsOnABoxSource() throws {
        let card = try card()
        for source in ["Comcast", "TV/HDMI", "HDMI2"] {
            var sw = TVAppSwitch()
            sw.tap(try app("Xfinity", card), in: card, tv: TV(isOff: true), now: t0)
            XCTAssertNil(sw.observe(TV(source: "Netflix"), in: card, now: t0 + 10), "waking, its last app isn't the box")
            XCTAssertEqual(sw.observe(TV(source: source), in: card, now: t0 + 20), .confirmed("Xfinity"), source)
        }
    }

    func testBoxTileTakesAnyMoveAwayFromThePreviousAppAsASoftSignal() throws {
        let card = try card()
        var sw = TVAppSwitch()
        sw.tap(try app("Xfinity", card), in: card, tv: TV(source: "Netflix", appId: "11101200001"), now: t0)
        // An app ID change alone, with the source stuck on Netflix.
        XCTAssertEqual(sw.observe(TV(source: "Netflix", appId: "org.tizen.tv-viewer"), in: card, now: t0 + 4),
                       .confirmed("Xfinity"))
    }

    func testSoftSignalIsOnlyForTheBoxTile() throws {
        let card = try card()
        var sw = TVAppSwitch()
        sw.tap(try app("Prime Video", card), in: card, tv: TV(source: "Netflix"), now: t0)
        XCTAssertNil(sw.observe(TV(source: "Hulu"), in: card, now: t0 + 4))
        XCTAssertTrue(sw.isPending("Prime Video"))
    }

    func testBoxTileSoftSignalIgnoresAMoveOntoAnotherTile() throws {
        let card = try card()
        var sw = TVAppSwitch()
        sw.tap(try app("Xfinity", card), in: card, tv: TV(source: "Netflix"), now: t0)
        XCTAssertNil(sw.observe(TV(source: "Prime Video"), in: card, now: t0 + 4))
    }

    func testAlreadyOnTheAppSettlesAsConfirmedAfterAMoment() throws {
        let card = try card()
        var sw = TVAppSwitch()
        sw.tap(try app("Netflix", card), in: card, tv: TV(source: "Netflix", updated: "a"), now: t0)
        XCTAssertTrue(sw.isPending("Netflix"))
        XCTAssertNil(sw.observe(TV(source: "Netflix", updated: "a"), in: card, now: t0 + 1))
        XCTAssertEqual(sw.nextDeadline, t0 + TVAppSwitch.alreadyThereTimeout)
        XCTAssertEqual(sw.observe(TV(source: "Netflix", updated: "a"), in: card, now: t0 + TVAppSwitch.alreadyThereTimeout),
                       .confirmed("Netflix"))
        XCTAssertNil(sw.failed)
    }

    // MARK: Retarget

    func testANewTapRetargetsAndKeepsTheLastConfirmedHighlight() throws {
        let card = try card()
        var sw = TVAppSwitch()
        sw.tap(try app("Prime Video", card), in: card, tv: TV(source: "Netflix"), now: t0)
        sw.tap(try app("Hulu", card) , in: card, tv: TV(source: "Netflix"), now: t0 + 3)
        XCTAssertFalse(sw.isPending("Prime Video"))
        XCTAssertTrue(sw.isPending("Hulu"))
        XCTAssertEqual(sw.current(live: nil), "Netflix")
        XCTAssertEqual(sw.nextDeadline, t0 + 3 + TVAppSwitch.timeout)
        // The first target arriving no longer settles it.
        XCTAssertNil(sw.observe(TV(source: "Prime Video"), in: card, now: t0 + 5))
        XCTAssertEqual(sw.observe(TV(source: "Hulu"), in: card, now: t0 + 8), .confirmed("Hulu"))
    }

    func testRetargetClearsDidntSwitch() throws {
        let card = try card()
        var sw = TVAppSwitch()
        sw.tap(try app("Prime Video", card), in: card, tv: TV(source: "Netflix", updated: "a"), now: t0)
        sw.observe(TV(source: "Netflix", updated: "b"), in: card, now: t0 + 2)
        XCTAssertEqual(sw.observe(TV(source: "Netflix", updated: "b"), in: card, now: t0 + 15), .timedOut("Prime Video"))
        sw.tap(try app("Hulu", card), in: card, tv: TV(source: "Netflix", updated: "b"), now: t0 + 16)
        XCTAssertNil(sw.failed)
    }

    // MARK: TV off

    func testTurningOffCancels() throws {
        let card = try card()
        var sw = TVAppSwitch()
        sw.tap(try app("Prime Video", card), in: card, tv: TV(source: "Netflix"), now: t0)
        XCTAssertEqual(sw.observe(TV(isOff: true), in: card, now: t0 + 3), .cancelled("Prime Video"))
        XCTAssertNil(sw.pending)
        XCTAssertNil(sw.failed)
    }

    func testWakingTheTVWaitsLongerAndOffBeforeWakingIsNotACancel() throws {
        let card = try card()
        var sw = TVAppSwitch()
        sw.tap(try app("Prime Video", card), in: card, tv: TV(isOff: true), now: t0)
        XCTAssertEqual(sw.nextDeadline, t0 + TVAppSwitch.wakeTimeout)
        XCTAssertNil(sw.current(live: "Netflix"), "nothing was lit with the TV off")
        XCTAssertNil(sw.observe(TV(isOff: true), in: card, now: t0 + 5))
        XCTAssertNil(sw.observe(TV(source: "Netflix"), in: card, now: t0 + 20), "past 15 s, but it had to wake")
        XCTAssertEqual(sw.observe(TV(source: "Prime Video"), in: card, now: t0 + 30), .confirmed("Prime Video"))
    }

    func testTurningOffAfterWakingCancels() throws {
        let card = try card()
        var sw = TVAppSwitch()
        sw.tap(try app("Prime Video", card), in: card, tv: TV(isOff: true), now: t0)
        sw.observe(TV(source: "Netflix"), in: card, now: t0 + 10)
        XCTAssertEqual(sw.observe(TV(isOff: true), in: card, now: t0 + 12), .cancelled("Prime Video"))
    }

    // MARK: Timeout

    func testNoWordByTheDeadlineClearsQuietly() throws {
        let card = try card()
        var sw = TVAppSwitch()
        sw.tap(try app("Prime Video", card), in: card, tv: TV(source: "Netflix", updated: "a"), now: t0)
        XCTAssertNil(sw.observe(TV(source: "Netflix", updated: "a"), in: card, now: t0 + 14))
        XCTAssertEqual(sw.observe(TV(source: "Netflix", updated: "a"), in: card, now: t0 + 15), .expired("Prime Video"))
        XCTAssertNil(sw.pending)
        XCTAssertNil(sw.failed)
    }

    func testAFreshReportStillOnThePreviousAppSaysDidntSwitch() throws {
        let card = try card()
        var sw = TVAppSwitch()
        sw.tap(try app("Prime Video", card), in: card, tv: TV(source: "Netflix", updated: "a"), now: t0)
        XCTAssertNil(sw.observe(TV(source: "Netflix", updated: "b"), in: card, now: t0 + 6))
        XCTAssertEqual(sw.observe(TV(source: "Netflix", updated: "b"), in: card, now: t0 + 15), .timedOut("Prime Video"))
        XCTAssertNil(sw.pending)
        XCTAssertTrue(sw.didntSwitch("Prime Video"))
        XCTAssertEqual(sw.current(live: "Netflix"), "Netflix")
        XCTAssertEqual(sw.nextDeadline, t0 + 15 + TVAppSwitch.failedHintDuration)
        // The hint goes after a few seconds.
        sw.observe(TV(source: "Netflix", updated: "b"), in: card, now: t0 + 15 + TVAppSwitch.failedHintDuration)
        XCTAssertNil(sw.failed)
        XCTAssertNil(sw.nextDeadline)
    }

    func testAStuckInputIsNotEvidenceItDidntSwitch() throws {
        let card = try card()
        var sw = TVAppSwitch()
        // Apps Samsung can't name show as TV/HDMI too.
        sw.tap(try app("Prime Video", card), in: card, tv: TV(source: "TV/HDMI", updated: "a"), now: t0)
        sw.observe(TV(source: "TV/HDMI", updated: "b"), in: card, now: t0 + 6)
        XCTAssertEqual(sw.observe(TV(source: "TV/HDMI", updated: "b"), in: card, now: t0 + 15), .expired("Prime Video"))
        XCTAssertNil(sw.failed)
    }

    func testAMoveElsewhereIsNotDidntSwitch() throws {
        let card = try card()
        var sw = TVAppSwitch()
        sw.tap(try app("Prime Video", card), in: card, tv: TV(source: "Netflix", updated: "a"), now: t0)
        sw.observe(TV(source: "Hulu", updated: "b"), in: card, now: t0 + 6)
        XCTAssertEqual(sw.observe(TV(source: "Hulu", updated: "b"), in: card, now: t0 + 15), .expired("Prime Video"))
    }

    func testATileThatsGoneCancels() throws {
        let card = try card()
        var sw = TVAppSwitch()
        let other = DashboardTVRemoteConfiguration.TVApp(name: "Gone")
        sw.tap(other, in: card, tv: TV(source: "Netflix"), now: t0)
        XCTAssertEqual(sw.observe(TV(source: "Netflix"), in: card, now: t0 + 1), .cancelled("Gone"))
    }

    // MARK: Matching

    func testTVShows() throws {
        let card = try card()
        XCTAssertTrue(card.tvShows(try app("Netflix", card), source: " netflix ", appId: nil))
        XCTAssertFalse(card.tvShows(try app("Netflix", card), source: "TV/HDMI", appId: nil))
        XCTAssertTrue(card.tvShows(try app("HBO Max", card), source: "HBO Max", appId: nil))
        XCTAssertTrue(card.tvShows(try app("HBO Max", card), source: nil, appId: "3202301029760"))
        XCTAssertFalse(card.tvShows(try app("HBO Max", card), source: "Netflix", appId: "11101200001"))
        XCTAssertTrue(card.tvShows(try app("Xfinity", card), source: "Comcast", appId: nil))
        XCTAssertTrue(card.tvShows(try app("Xfinity", card), source: "TV/HDMI", appId: nil))
        XCTAssertFalse(card.tvShows(try app("Xfinity", card), source: "Netflix", appId: nil))
        XCTAssertFalse(card.tvShows(try app("Xfinity", card), source: nil, appId: nil))
    }
}
