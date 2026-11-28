import XCTest
@testable import Hassonic

/// The Music tab's two layouts: which one the state asks for, holding still
/// under a finger, and which speaker the start layout offers first.
final class MusicTabLayoutTests: XCTestCase {
    private func zone(_ id: String, source: String? = nil, kind: MusicZone.Kind = .speaker,
                      members: [String] = [], enabled: Bool = true) -> MusicZone {
        MusicZone(entityId: id, displayName: id, kind: kind, sourceName: source ?? id, icon: "hifispeaker.fill",
                  memberEntityIds: members, isEnabled: enabled, defaultVolume: nil, proxy: nil)
    }

    private lazy var kitchen = zone("kitchen", source: "Kitchen")
    private lazy var living = zone("living", source: "Living Room")
    private lazy var office = zone("office", source: "Office")
    private lazy var patio = zone("patio", source: "Patio")
    private lazy var downstairs = zone("downstairs", source: "Downstairs", kind: .group, members: ["kitchen", "living"])
    private lazy var zones = [kitchen, living, office, patio, downstairs]

    // MARK: - Wanted layout

    func testOnlyReallyPlayingWantsThePlayingLayout() {
        XCTAssertEqual(MusicTabLayout.wanted(live: true), .playing)
        XCTAssertEqual(MusicTabLayout.wanted(live: false), .start)
    }

    private func player(_ state: String, changed ago: TimeInterval) -> HAEntityState {
        HAEntityState(entityId: "media_player.spotify", state: state,
                      attributes: ["media_title": .string("Song")],
                      lastChanged: ISO8601DateFormatter().string(from: Date().addingTimeInterval(-ago)))
    }

    private func wanted(_ entity: HAEntityState) -> MusicTabMode {
        MusicTabLayout.wanted(live: ZonesActivityLifecycle.isLive(entity, now: Date()))
    }

    func testPlayingShowsThePlayingLayout() {
        XCTAssertEqual(wanted(player("playing", changed: 5 * 60 * 60)), .playing)
    }

    func testAQuickPauseKeepsThePlayingLayout() {
        XCTAssertEqual(wanted(player("paused", changed: 20)), .playing)
    }

    /// An Echo left paused for hours with an old track loaded mustn't hold
    /// the tab in the playing layout.
    func testAStalePauseShowsTheStartLayout() {
        XCTAssertEqual(wanted(player("paused", changed: 3 * 60 * 60)), .start)
    }

    // MARK: - Latch

    func testChangesLandAtOnceWhenNobodyIsTouching() {
        var latch = MusicTabModeLatch(.start)
        XCTAssertTrue(latch.want(.playing))
        XCTAssertEqual(latch.shown, .playing)
        XCTAssertFalse(latch.want(.playing), "asking again changes nothing")
    }

    func testAStartWaitsForTheFingerToLift() {
        var latch = MusicTabModeLatch(.start)
        latch.hold(true)
        XCTAssertFalse(latch.want(.playing))
        XCTAssertEqual(latch.shown, .start, "nothing moves under the finger")
        XCTAssertTrue(latch.hold(false))
        XCTAssertEqual(latch.shown, .playing)
    }

    func testAStopAndRestartWhileTouchingLeavesTheLayoutAlone() {
        var latch = MusicTabModeLatch(.playing)
        latch.hold(true)
        latch.want(.start)
        latch.want(.playing)
        XCTAssertFalse(latch.hold(false))
        XCTAssertEqual(latch.shown, .playing)
        XCTAssertNil(latch.pending)
    }

    func testOnlyTheLatestWishLands() {
        var latch = MusicTabModeLatch(.start)
        latch.hold(true)
        latch.want(.playing)
        latch.want(.start)
        XCTAssertFalse(latch.hold(false))
        XCTAssertEqual(latch.shown, .start)
    }

    // MARK: - Default speaker

    func testThePickedSpeakerComesFirst() {
        let target = MusicTabLayout.defaultTarget(zones: zones, picked: "office", rememberedSource: "Kitchen")
        XCTAssertEqual(target?.id, "office")
    }

    func testThenWhereTheAccountLastPlayed() {
        let target = MusicTabLayout.defaultTarget(zones: zones, picked: nil, rememberedSource: " living room ")
        XCTAssertEqual(target?.id, "living")
    }

    func testAPickThatNoLongerExistsFallsBack() {
        let target = MusicTabLayout.defaultTarget(zones: zones, picked: "gone", rememberedSource: "Patio")
        XCTAssertEqual(target?.id, "patio")
    }

    func testNothingToGoOnAsks() {
        XCTAssertNil(MusicTabLayout.defaultTarget(zones: zones, picked: nil, rememberedSource: nil))
        XCTAssertNil(MusicTabLayout.defaultTarget(zones: zones, picked: nil, rememberedSource: ""))
    }
}
