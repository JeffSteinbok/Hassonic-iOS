import SwiftUI

// MARK: - TVRemoteCardView

/// A TV and the box plugged into it, each with its own panel, both always on
/// screen. Drawn as dark remotes in light and dark mode alike.
///
///     SAMSUNG TV                ⏻
///     VOL    ( round pad )      ⌂
///      🔇                        ↩  ⏯  123
///
///     XFINITY                   |  APPS
///     PG   A ◇ B   CH           |  [Netflix] [Xfinity]
///          C ◇ D                |  [Prime]   [HBO Max]
///     ↩  Exit  Guide  i  Xfinity|  [Hulu            ]
///     ⏪  ⏯  ⏩  ⏺  123          |
///     TV is off             ● ○
///
/// With TV apps, the box's panel is the first of two pages, the apps the
/// second: swipe across the panel to switch (a swipe anywhere else in a room
/// still changes rooms). It opens on the apps unless the TV is on the box.
struct TVRemoteCardView: View {
    let configuration: DashboardTVRemoteConfiguration
    /// The app the TV is in, if it certainly is one: shown on the TV panel,
    /// and the box panel is greyed out, since the box isn't on screen.
    var tvApp: String? = nil
    /// The TV media player's `source`: picks the app that's lit, and which
    /// page the box's panel opens on.
    var tvSource: String? = nil
    /// The TV media player's `app_id`: with `tvSource`, how a tapped app
    /// tile knows the TV got there.
    var tvAppId: String? = nil
    /// The TV media player's `last_updated`, so a tapped tile can tell a
    /// fresh report from an old one.
    var tvUpdated: String? = nil
    /// The TV is off: every key but its power is greyed out, the box's too,
    /// since nothing they send would show.
    var tvIsOff = false
    /// Asks Home Assistant to re-read the TV's state, which otherwise can
    /// lag a power-on by many seconds.
    var refreshTV: () -> Void = {}
    /// Fetches an app tile's logo, a Home Assistant path.
    var loadAppImage: (String) async -> UIImage? = { _ in nil }
    let isAvailable: Bool
    let perform: ([TVRemoteAction]) -> Void

    /// Which page of the box's panel is showing, when it has the apps too.
    enum BoxPage: Hashable { case keys, apps }
    @State private var boxPage: BoxPage?

    @State private var presses = 0
    /// Power was pressed while the TV was off: treat it as on until Home
    /// Assistant catches up, or for 30 seconds if it never does.
    @State private var assumedOnUntil: Date?
    @State private var keypad: TVRemoteSide?
    @StateObject private var voice = VoiceCommandListener()
    /// The last command sent, or why listening couldn't start, shown on the
    /// box panel for a few seconds.
    @State private var voiceNote: String?
    /// An app tile tapped and not yet on the TV.
    @State private var appSwitch = TVAppSwitch()

    var body: some View {
        VStack(spacing: 12) {
            if let tv = configuration.tv {
                TVPanel(name: tv.displayName, app: tvApp, isOff: isOff, press: { press($0, on: .tv) }, showKeypad: { keypad = .tv })
            }
            if configuration.box != nil || !configuration.tvApps.isEmpty {
                boxArea
            }
        }
        .disabled(!isAvailable)
        .opacity(isAvailable ? 1 : 0.45)
        .sensoryFeedback(.impact(weight: .light), trigger: presses)
        .onChange(of: tvIsOff) { _, off in
            if !off { assumedOnUntil = nil }
        }
        .task(id: assumedOnUntil) {
            guard let until = assumedOnUntil else { return }
            // Nudge Home Assistant a couple of times, then give up assuming.
            for delay in [2.0, 5.0] {
                try? await Task.sleep(for: .seconds(delay))
                guard !Task.isCancelled, assumedOnUntil != nil else { return }
                refreshTV()
            }
            try? await Task.sleep(until: .now + .seconds(max(0, until.timeIntervalSinceNow)), clock: .continuous)
            if !Task.isCancelled { assumedOnUntil = nil }
        }
        .onChange(of: reportedTV) { _, tv in
            appSwitch.observe(tv, in: configuration)
        }
        .task(id: appSwitch.nextDeadline) {
            guard let deadline = appSwitch.nextDeadline else { return }
            try? await Task.sleep(for: .seconds(max(0, deadline.timeIntervalSinceNow)))
            if !Task.isCancelled { appSwitch.observe(reportedTV, in: configuration) }
        }
        .task(id: appSwitch.pending?.deadline) {
            // Home Assistant can be slow to notice the TV switched: nudge it.
            guard appSwitch.pending != nil else { return }
            for delay in [3.0, 5.0] {
                try? await Task.sleep(for: .seconds(delay))
                guard !Task.isCancelled, appSwitch.pending != nil else { return }
                refreshTV()
            }
        }
        .onChange(of: boxIsIdle) { _, idle in
            if idle { voice.cancel() }
        }
        .onDisappear { voice.cancel() }
        .task(id: voiceNote) {
            guard voiceNote != nil else { return }
            try? await Task.sleep(for: .seconds(4))
            if !Task.isCancelled { voiceNote = nil }
        }
        .sheet(item: $keypad) { side in
            NumberPadSheet(title: configuration.device(side)?.displayName ?? "") { entry in
                presses += 1
                switch entry {
                case .digit(let digit): perform(configuration.digitActions(digit, on: side))
                case .key(let key): perform(configuration.actions(for: key, on: side))
                }
            }
            .presentationDetents([.medium])
        }
    }

    private var isOff: Bool { tvIsOff && assumedOnUntil == nil }

    /// The box's panel, and the apps beside it as a second page, with dots
    /// and why the box is greyed out on one line underneath.
    @ViewBuilder
    private var boxArea: some View {
        let apps = configuration.tvApps
        let hasBox = configuration.box != nil
        VStack(spacing: 8) {
            if hasBox, !apps.isEmpty {
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 12) {
                        boxPanel
                            .containerRelativeFrame(.horizontal)
                            .id(BoxPage.keys)
                        appsPanel(apps)
                            .frame(maxHeight: .infinity)
                            .containerRelativeFrame(.horizontal)
                            .id(BoxPage.apps)
                    }
                    // Both pages as tall as the taller: the box's keys.
                    .fixedSize(horizontal: false, vertical: true)
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.viewAligned)
                .scrollIndicators(.hidden)
                .scrollPosition(id: $boxPage)
                .accessibilityIdentifier("remote.boxPager")
            } else if hasBox {
                boxPanel
            } else {
                appsPanel(apps)
            }
            // The apps work while the TV is off (opening one turns it on), so
            // their page only says so; the box's says why it's greyed out.
            let reason = shownPage == .keys ? boxDisabledReason
                : !isAvailable ? "Home Assistant is disconnected" : isOff ? "TV is off" : nil
            if reason != nil || (hasBox && !apps.isEmpty) {
                HStack(spacing: 8) {
                    if let reason {
                        Label(reason, systemImage: "info.circle")
                            .font(.footnote).foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .accessibilityIdentifier("remote.boxDisabledReason")
                    }
                    Spacer(minLength: 0)
                    if hasBox, !apps.isEmpty {
                        BoxPageDots(page: shownPage, select: turn(to:))
                    }
                }
                .frame(minHeight: 24)
                .padding(.horizontal, 4)
                .animation(.easeInOut(duration: 0.2), value: reason)
            }
        }
        .onAppear {
            if boxPage == nil { boxPage = defaultBoxPage }
            #if DEBUG && targetEnvironment(simulator)
            if let name = DemoMode.openTVApp, appSwitch.pending == nil, let app = configuration.tvApp(named: name) {
                open(app)
            }
            #endif
        }
        .onChange(of: tvIsOnBox) { _, onBox in
            // Follow the TV: onto the box's keys when it switches to the
            // box, onto the apps when it leaves for one.
            turn(to: onBox ? .keys : .apps)
        }
    }

    private var boxPanel: some View {
        let box = configuration.box
        return BoxPanel(name: box?.displayName ?? "", menuLabel: box?.kind.displayName ?? "",
                 voice: configuration.boxTakesVoice ? BoxPanel.Voice(
                    isListening: voice.state == .listening,
                    caption: voice.state == .listening ? (voice.transcript.isEmpty ? "Listening…" : voice.transcript) : voiceNote,
                    favorites: configuration.voiceFavorites,
                    toggle: toggleVoice,
                    send: sendVoice
                 ) : nil,
                 press: { press($0, on: .box) }, showKeypad: { keypad = .box })
            .disabled(boxIsIdle)
            // Dimmed darker rather than faded, which would wash a
            // dark panel out to grey on a light background.
            .overlay {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(.black.opacity(isOff ? 0.75 : boxIsIdle ? 0.55 : 0))
                    .allowsHitTesting(false)
            }
            .animation(.easeInOut(duration: 0.2), value: [isOff, boxIsIdle])
            .accessibilityHint(boxDisabledReason ?? "")
    }

    private func appsPanel(_ apps: [DashboardTVRemoteConfiguration.TVApp]) -> some View {
        AppsPanel(apps: apps,
                  current: appSwitch.current(live: isOff ? nil : configuration.currentTVApp(source: tvSource)?.id),
                  pending: appSwitch.pending?.app,
                  failed: appSwitch.failed?.app,
                  loadImage: loadAppImage,
                  open: open)
    }

    private var tvIsOnBox: Bool { !isOff && configuration.tvIsOnBox(source: tvSource) }

    private var defaultBoxPage: BoxPage { tvIsOnBox ? .keys : .apps }

    /// The page on screen, before the pager has reported one.
    private var shownPage: BoxPage {
        guard configuration.box != nil else { return .apps }
        guard !configuration.tvApps.isEmpty else { return .keys }
        return boxPage ?? defaultBoxPage
    }

    private func turn(to page: BoxPage) {
        guard configuration.box != nil, !configuration.tvApps.isEmpty, page != boxPage else { return }
        withAnimation(.snappy) { boxPage = page }
    }

    /// Opens an app, turning the TV on first if it's off.
    private func open(_ app: DashboardTVRemoteConfiguration.TVApp) {
        presses += 1
        appSwitch.tap(app, in: configuration, tv: reportedTV)
        if isOff { assumedOnUntil = .now + 30 }
        perform(configuration.appActions(app))
    }

    /// What Home Assistant says the TV is showing, not what's assumed.
    private var reportedTV: TVAppSwitch.TVState {
        TVAppSwitch.TVState(source: tvSource, appId: tvAppId, isOff: tvIsOff, updated: tvUpdated)
    }

    /// The box isn't on screen: the TV is off, or showing one of its own apps.
    private var boxIsIdle: Bool { boxDisabledReason != nil }

    private var boxDisabledReason: String? {
        if !isAvailable { return "Home Assistant is disconnected" }
        return configuration.boxDisabledReason(tvIsOff: isOff, runningApp: tvApp)
    }

    /// Starts listening, or, mid-command, sends what's been heard so far.
    private func toggleVoice() {
        if voice.state == .listening {
            voice.stop()
            return
        }
        voiceNote = nil
        Task {
            await voice.start { command in sendVoice(command) }
            switch voice.state {
            case .denied: voiceNote = "Turn on the microphone and speech recognition in Settings"
            case .unavailable: voiceNote = "Voice isn't available right now"
            default: break
            }
            voice.reset()
        }
    }

    /// Sends a command to the box as if it had been spoken.
    private func sendVoice(_ command: String) {
        presses += 1
        perform(configuration.voiceActions(command))
        voiceNote = "“\(command)”"
    }

    private func press(_ key: TVRemoteKey, on side: TVRemoteSide) {
        presses += 1
        if key == .power, side == .tv {
            // Off → assume on until Home Assistant catches up. A second press
            // while it's only assumed on is turning it back off.
            assumedOnUntil = isOff ? .now + 30 : nil
        }
        perform(configuration.actions(for: key, on: side))
    }
}

extension TVRemoteSide: Identifiable {
    var id: String { rawValue }
}

// MARK: - Colors

/// Fixed, not semantic: the panels are drawn as dark remotes.
private enum RemoteColors {
    static let tvPanel = Color(hex: "#121214")
    static let tvKey = Color(hex: "#1E1F23")
    static let tvKeyPressed = Color(hex: "#2C2D32")
    static let tvCenter = Color(hex: "#2A2B2F")
    static let boxPanel = Color(hex: "#2A2C31")
    static let boxKey = Color(hex: "#3A3D43")
    static let boxKeyPressed = Color(hex: "#4A4E55")
    static let boxPad = Color(hex: "#4A4D54")
    static let label = Color(hex: "#E9EAEE")
    static let caption = Color(hex: "#A3A6AD")
    static let power = Color(hex: "#F0503F")
}

// MARK: - Samsung panel

private struct TVPanel: View {
    let name: String
    /// What the TV is showing, if it's an app.
    let app: String?
    /// Every key but power is greyed out.
    let isOff: Bool
    let press: (TVRemoteKey) -> Void
    let showKeypad: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                // Room for the caption, which spans the panel's top.
                Color.clear.frame(width: 52, height: 44)
                Spacer(minLength: 8)
                Rocker(caption: "VOL", upImage: "plus", downImage: "minus",
                       upLabel: TVRemoteKey.volumeUp.label, downLabel: TVRemoteKey.volumeDown.label,
                       width: 52, height: 148, radius: 26, fill: RemoteColors.tvKey,
                       onUp: { press(.volumeUp) }, onDown: { press(.volumeDown) })
                    .greyedOut(isOff)
                Spacer(minLength: 8)
                roundKey(.mute, systemImage: "speaker.slash.fill")
                    .greyedOut(isOff)
                    .padding(.leading, 4)
            }
            Spacer(minLength: 8)
            RoundPad(onDirection: { press(TVRemoteKey($0)) })
                .greyedOut(isOff)
                .padding(.top, 52)
            Spacer(minLength: 8)
            VStack(spacing: 8) {
                roundKey(.power, systemImage: "power", tint: RemoteColors.power)
                Group {
                    roundKey(.home, systemImage: "house")
                    roundKey(.back, systemImage: "arrow.uturn.backward")
                    roundKey(.playPause, systemImage: "playpause.fill")
                    Button(action: showKeypad) {
                        Text("123")
                            .font(.subheadline.weight(.bold))
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(KeyStyle(shape: Circle(), fill: RemoteColors.tvKey, pressed: RemoteColors.tvKeyPressed))
                    .accessibilityLabel("\(name) number keys")
                }
                .greyedOut(isOff)
            }
        }
        .overlay(alignment: .topLeading) {
            // Same place as the box panel's caption: the panel's top-left.
            VStack(alignment: .leading, spacing: 3) {
                PanelCaption(name)
                if let app {
                    Text(app)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(RemoteColors.label)
                        .lineLimit(1)
                        .accessibilityLabel("Showing \(app)")
                }
            }
            .padding(.trailing, 60)
        }
        .foregroundStyle(RemoteColors.label)
        .padding(16)
        .background(RemoteColors.tvPanel, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private func roundKey(_ key: TVRemoteKey, systemImage: String, tint: Color? = nil) -> some View {
        Button {
            press(key)
        } label: {
            Image(systemName: systemImage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint ?? RemoteColors.label)
                .frame(width: 44, height: 44)
        }
        .buttonStyle(KeyStyle(shape: Circle(), fill: RemoteColors.tvKey, pressed: RemoteColors.tvKeyPressed))
        .accessibilityLabel("\(name) \(key.label)")
    }
}

private extension View {
    /// A key that does nothing while the TV is off: faded and untappable.
    func greyedOut(_ greyed: Bool) -> some View {
        disabled(greyed)
            .opacity(greyed ? 0.15 : 1)
            .animation(.easeInOut(duration: 0.2), value: greyed)
    }
}

/// The Samsung pad: a ring of arrows around a round select key.
private struct RoundPad: View {
    let onDirection: (RemoteDirection) -> Void
    private let size: CGFloat = 180

    var body: some View {
        ZStack {
            Circle()
                .fill(RemoteColors.tvKey)
                .overlay(Circle().strokeBorder(.white.opacity(0.08), lineWidth: 1))
            VStack(spacing: 0) {
                arrow(.up)
                HStack(spacing: 0) {
                    arrow(.left)
                    Button {
                        onDirection(.ok)
                    } label: {
                        Circle()
                            .fill(RemoteColors.tvCenter)
                            .frame(width: 84, height: 84)
                            .overlay(Circle().strokeBorder(RemoteColors.tvPanel, lineWidth: 4))
                    }
                    .buttonStyle(PressScaleButtonStyle())
                    .accessibilityLabel("Select")
                    arrow(.right)
                }
                arrow(.down)
            }
        }
        .frame(width: size, height: size)
    }

    private func arrow(_ direction: RemoteDirection) -> some View {
        Button {
            onDirection(direction)
        } label: {
            Image(systemName: direction.systemImage)
                .font(.footnote.weight(.bold))
                .foregroundStyle(RemoteColors.caption)
                .frame(width: 46, height: 46)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleButtonStyle())
        .accessibilityLabel(direction.label)
    }
}

// MARK: - Xfinity panel

private struct BoxPanel: View {
    /// The microphone key, for a box that takes spoken commands.
    struct Voice {
        let isListening: Bool
        /// "Listening…", the words so far, or the command just sent.
        let caption: String?
        /// Saved commands, offered by the favorites key.
        let favorites: [DashboardTVRemoteConfiguration.VoiceFavorite]
        let toggle: () -> Void
        let send: (String) -> Void
    }

    let name: String
    /// The main-menu key's wordmark.
    let menuLabel: String
    var voice: Voice?
    let press: (TVRemoteKey) -> Void
    let showKeypad: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Top-aligned, so the name sits where the TV panel's does.
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    PanelCaption(name)
                    if let caption = voice?.caption {
                        Text(caption)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(RemoteColors.label)
                            .lineLimit(2)
                            .transition(.opacity)
                    }
                }
                Spacer(minLength: 0)
                if let voice {
                    if !voice.favorites.isEmpty {
                        FavoritesKey(favorites: voice.favorites, send: voice.send)
                    }
                    MicKey(isListening: voice.isListening, action: voice.toggle)
                }
            }
            .animation(.easeInOut(duration: 0.2), value: voice?.caption)
            HStack(spacing: 0) {
                Rocker(caption: "PG", upImage: "chevron.up", downImage: "chevron.down",
                       upLabel: TVRemoteKey.pageUp.label, downLabel: TVRemoteKey.pageDown.label,
                       width: 66, height: 174, radius: 14, fill: RemoteColors.boxKey,
                       onUp: { press(.pageUp) }, onDown: { press(.pageDown) })
                Spacer(minLength: 4)
                DiamondPad(onDirection: { press(TVRemoteKey($0)) }, onColorKey: press)
                Spacer(minLength: 4)
                Rocker(caption: "CH", upImage: "chevron.up", downImage: "chevron.down",
                       upLabel: TVRemoteKey.channelUp.label, downLabel: TVRemoteKey.channelDown.label,
                       width: 66, height: 174, radius: 14, fill: RemoteColors.boxKey,
                       onUp: { press(.channelUp) }, onDown: { press(.channelDown) })
            }
            HStack(spacing: 8) {
                key(.back) { Image(systemName: "arrow.uturn.backward") }
                key(.exit) { Text("Exit") }
                key(.guide) { Text("Guide") }
                key(.info) { Image(systemName: "info") }
                key(.menu, label: "\(menuLabel) menu") {
                    Text(menuLabel)
                        .font(.system(.subheadline, design: .rounded, weight: .heavy))
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                }
            }
            HStack(spacing: 8) {
                key(.rewind) { Image(systemName: "backward.fill") }
                key(.playPause) { Image(systemName: "playpause.fill") }
                key(.fastForward) { Image(systemName: "forward.fill") }
                key(.record) { Image(systemName: "circle.fill").foregroundStyle(RemoteColors.power) }
                Button(action: showKeypad) {
                    Text("123")
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity, minHeight: 46)
                }
                .buttonStyle(KeyStyle(shape: RoundedRectangle(cornerRadius: 12, style: .continuous), fill: RemoteColors.boxKey, pressed: RemoteColors.boxKeyPressed))
                .accessibilityLabel("\(name) number keys")
            }
        }
        .foregroundStyle(RemoteColors.label)
        .padding(16)
        .background(RemoteColors.boxPanel, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private func key(_ key: TVRemoteKey, label: String? = nil, @ViewBuilder content: () -> some View) -> some View {
        Button {
            press(key)
        } label: {
            content()
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 46)
                .padding(.horizontal, 2)
        }
        .buttonStyle(KeyStyle(shape: RoundedRectangle(cornerRadius: 12, style: .continuous), fill: RemoteColors.boxKey, pressed: RemoteColors.boxKeyPressed))
        .accessibilityLabel(label ?? key.label)
    }
}

// MARK: - Apps panel

/// The TV's apps as tiles in their brand colours, two to a row (a last one
/// on its own takes the whole row), filling the panel's height. The one on
/// screen gets a white ring.
private struct AppsPanel: View {
    typealias App = DashboardTVRemoteConfiguration.TVApp

    let apps: [App]
    /// The id of the app on screen.
    let current: String?
    /// The id of the app being switched to, if any.
    let pending: String?
    /// The id of an app that didn't come up in time.
    let failed: String?
    let loadImage: (String) async -> UIImage?
    let open: (App) -> Void

    private var rows: [[App]] {
        stride(from: 0, to: apps.count, by: 2).map { Array(apps[$0..<min($0 + 2, apps.count)]) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            PanelCaption("Apps")
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 10) {
                    ForEach(row) { app in
                        AppTile(app: app, isCurrent: app.id == current, isPending: app.id == pending,
                                didntSwitch: app.id == failed, loadImage: loadImage) { open(app) }
                    }
                }
                .frame(minHeight: 64, maxHeight: .infinity)
            }
        }
        .padding(16)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(RemoteColors.boxPanel, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .animation(.easeInOut(duration: 0.2), value: [current, pending, failed])
    }
}

private struct AppTile: View {
    let app: DashboardTVRemoteConfiguration.TVApp
    let isCurrent: Bool
    /// Tapped, and the TV hasn't reported it yet: a fainter ring and a
    /// spinner.
    let isPending: Bool
    /// Tapped, and the TV never reported it: a quiet note for a moment.
    let didntSwitch: Bool
    let loadImage: (String) async -> UIImage?
    let action: () -> Void

    @State private var logo: UIImage?

    private var color: Color { app.color.map { Color(hex: $0) } ?? RemoteColors.boxKey }

    /// A light brand colour (Hulu's green) takes dark text.
    private var isLight: Bool {
        guard let hex = app.color, DashboardTVRemoteConfiguration.TVApp.isHexColor(hex),
              let value = UInt32(hex.dropFirst(), radix: 16) else { return false }
        let (r, g, b) = (Double(value >> 16 & 0xFF), Double(value >> 8 & 0xFF), Double(value & 0xFF))
        return (0.299 * r + 0.587 * g + 0.114 * b) / 255 > 0.6
    }

    var body: some View {
        Button(action: action) {
            ZStack {
                if let logo {
                    Image(uiImage: logo)
                        .resizable()
                        .scaledToFit()
                        // The same size in a full-width tile as a half one.
                        .frame(maxWidth: 130, maxHeight: 40)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                } else {
                    Text(app.name)
                        .font(.headline.weight(.heavy))
                        .foregroundStyle(isLight ? Color.black : .white)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 8)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(color, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                // A ring a little outside the tile, so it reads on any colour.
                RoundedRectangle(cornerRadius: 19, style: .continuous)
                    .strokeBorder(.white, lineWidth: 2.5)
                    .padding(-4)
                    .opacity(isCurrent ? 1 : isPending ? 0.5 : 0)
            }
            .overlay(alignment: .topTrailing) {
                if isPending {
                    ProgressView()
                        .controlSize(.small)
                        .tint(.white)
                        .frame(width: 24, height: 24)
                        .background(.black.opacity(0.55), in: Circle())
                        .padding(5)
                        .transition(.opacity)
                        .accessibilityIdentifier("remote.app.\(app.name).pending")
                }
            }
            .overlay(alignment: .bottom) {
                if didntSwitch {
                    Text("Didn’t switch")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.9))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(.black.opacity(0.6), in: Capsule())
                        .padding(.bottom, 5)
                        .transition(.opacity)
                        .accessibilityIdentifier("remote.app.\(app.name).didntSwitch")
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(PressScaleButtonStyle())
        .accessibilityLabel("Open \(app.name)")
        .accessibilityValue(isPending ? "Switching" : didntSwitch ? "Didn’t switch" : isCurrent ? "On the TV" : "")
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
        .accessibilityIdentifier("remote.app.\(app.name)")
        .task(id: app.image) {
            guard let path = app.image else { return }
            logo = await loadImage(path)
        }
    }
}

/// The box panel's two page dots, the current one filled. Tap one, or swipe
/// up or down with VoiceOver, to turn the page.
private struct BoxPageDots: View {
    let page: TVRemoteCardView.BoxPage
    let select: (TVRemoteCardView.BoxPage) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach([TVRemoteCardView.BoxPage.keys, .apps], id: \.self) { dot in
                Circle()
                    .fill(Color.primary.opacity(dot == page ? 0.85 : 0.25))
                    .frame(width: 7, height: 7)
                    .frame(width: 16, height: 24)
                    .contentShape(Rectangle())
                    .onTapGesture { select(dot) }
            }
        }
        .animation(.snappy, value: page)
        .sensoryFeedback(.selection, trigger: page)
        .accessibilityElement()
        .accessibilityLabel("Remote page")
        .accessibilityValue(page == .keys ? "Box keys, 1 of 2" : "Apps, 2 of 2")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: select(.apps)
            case .decrement: select(.keys)
            @unknown default: break
            }
        }
        .accessibilityIdentifier("remote.boxPageDots")
    }
}

/// The voice key: tap and say what you'd say into the box's own voice
/// remote. It pulses red while listening; tap again to send early.
private struct MicKey: View {
    let isListening: Bool
    let action: () -> Void

    @State private var pulse = false

    var body: some View {
        Button(action: action) {
            Image(systemName: isListening ? "waveform" : "mic.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isListening ? Color.white : RemoteColors.label)
                .symbolEffect(.variableColor.iterative, isActive: isListening)
                .frame(width: 44, height: 44)
                .background(isListening ? RemoteColors.power : RemoteColors.boxKey, in: Circle())
                .overlay {
                    Circle()
                        .stroke(RemoteColors.power.opacity(isListening ? 0.6 : 0), lineWidth: 3)
                        .scaleEffect(pulse ? 1.35 : 1)
                        .opacity(pulse ? 0 : 1)
                }
        }
        .buttonStyle(PressScaleButtonStyle())
        .onChange(of: isListening) { _, listening in
            pulse = false
            guard listening else { return }
            withAnimation(.easeOut(duration: 1).repeatForever(autoreverses: false)) { pulse = true }
        }
        .accessibilityLabel(isListening ? "Stop listening" : "Voice command")
        .accessibilityHint(isListening ? "Sends what you've said" : "Say what you'd say into the voice remote, like watch ESPN")
    }
}

/// The favorites key: a menu of saved voice commands, each sent as if
/// spoken.
private struct FavoritesKey: View {
    let favorites: [DashboardTVRemoteConfiguration.VoiceFavorite]
    let send: (String) -> Void

    var body: some View {
        Menu {
            ForEach(favorites) { favorite in
                Button { send(favorite.say) } label: {
                    if let icon = favorite.icon {
                        Label(favorite.name, systemImage: icon)
                    } else {
                        Text(favorite.name)
                    }
                }
            }
        } label: {
            Image(systemName: "star.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.yellow)
                .frame(width: 44, height: 44)
                .background(RemoteColors.boxKey, in: Circle())
        }
        .menuStyle(.button)
        .buttonStyle(PressScaleButtonStyle())
        .accessibilityLabel("Favorites")
        .accessibilityHint("Saved voice commands")
    }
}

/// X1's pad: a diamond with an OK ring, and the A–D keys in its corners.
private struct DiamondPad: View {
    let onDirection: (RemoteDirection) -> Void
    let onColorKey: (TVRemoteKey) -> Void
    private let size: CGFloat = 170

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(RemoteColors.boxPad)
                .frame(width: 110, height: 110)
                .rotationEffect(.degrees(45))
                .shadow(color: .black.opacity(0.35), radius: 4, y: 3)
            VStack(spacing: 0) {
                arrow(.up)
                HStack(spacing: 0) {
                    arrow(.left)
                    Button {
                        onDirection(.ok)
                    } label: {
                        Circle()
                            .strokeBorder(RemoteColors.label, lineWidth: 2)
                            .frame(width: 64, height: 64)
                            .contentShape(Circle())
                    }
                    .buttonStyle(PressScaleButtonStyle())
                    .accessibilityLabel("OK")
                    arrow(.right)
                }
                arrow(.down)
            }
            colorKey(.keyA, shape: AnyShape(Triangle()), x: -1, y: -1)
            colorKey(.keyB, shape: AnyShape(RoundedRectangle(cornerRadius: 6, style: .continuous)), x: 1, y: -1)
            colorKey(.keyC, shape: AnyShape(Circle()), x: -1, y: 1)
            colorKey(.keyD, shape: AnyShape(Diamond()), x: 1, y: 1)
        }
        .frame(width: size, height: size)
    }

    private func arrow(_ direction: RemoteDirection) -> some View {
        Button {
            onDirection(direction)
        } label: {
            Image(systemName: direction.systemImage)
                .font(.footnote.weight(.bold))
                .foregroundStyle(RemoteColors.caption)
                .frame(width: 34, height: 34)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleButtonStyle())
        .accessibilityLabel(direction.label)
    }

    private func colorKey(_ key: TVRemoteKey, shape: AnyShape, x: CGFloat, y: CGFloat) -> some View {
        Button {
            onColorKey(key)
        } label: {
            Text(key.label)
                .font(.footnote.weight(.bold))
                .foregroundStyle(RemoteColors.label)
                .offset(y: key == .keyA ? 3 : 0)
                .frame(width: 34, height: 34)
                .background(shape.fill(RemoteColors.boxKey))
                .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleButtonStyle())
        .accessibilityLabel(key.label)
        .offset(x: x * 66, y: y * 66)
    }
}

private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}

private struct Diamond: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
            path.closeSubpath()
        }
    }
}

// MARK: - Shared parts

private struct PanelCaption: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text.uppercased())
            .font(.footnote.weight(.bold))
            .tracking(1.4)
            .foregroundStyle(RemoteColors.caption)
            .lineLimit(1)
    }
}

/// Up and down halves around a small caption.
private struct Rocker: View {
    let caption: String
    let upImage: String
    let downImage: String
    let upLabel: String
    let downLabel: String
    let width: CGFloat
    let height: CGFloat
    let radius: CGFloat
    let fill: Color
    let onUp: () -> Void
    let onDown: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            half(upImage, accessibility: upLabel, action: onUp)
            Text(caption)
                .font(.caption2.weight(.bold))
                .tracking(0.8)
                .foregroundStyle(RemoteColors.caption)
                .accessibilityHidden(true)
            half(downImage, accessibility: downLabel, action: onDown)
        }
        .frame(width: width, height: height)
        .background(fill, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
    }

    private func half(_ systemImage: String, accessibility: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.headline)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleButtonStyle())
        .accessibilityLabel(accessibility)
    }
}

private struct KeyStyle<S: Shape>: ButtonStyle {
    let shape: S
    let fill: Color
    let pressed: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(shape.fill(configuration.isPressed ? pressed : fill))
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - NumberPadSheet

/// Number keys for one device, sent as they're tapped, like the physical
/// remote, with Last (previous channel) and Enter.
struct NumberPadSheet: View {
    enum Entry {
        case digit(Int)
        case key(TVRemoteKey)
    }

    let title: String
    let onEntry: (Entry) -> Void

    @Environment(\.dismiss) private var dismiss
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 3)

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(title)
                    .font(.title2.bold())
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
            }
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(1...9, id: \.self) { digitKey($0) }
                textKey("Last", accessibility: TVRemoteKey.lastChannel.label) { onEntry(.key(.lastChannel)) }
                digitKey(0)
                textKey("Enter", accessibility: TVRemoteKey.enter.label) { onEntry(.key(.enter)) }
            }
        }
        .padding(24)
    }

    private func digitKey(_ digit: Int) -> some View {
        Button {
            onEntry(.digit(digit))
        } label: {
            Text("\(digit)")
                .font(.title2.monospacedDigit().weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 52)
        }
        .buttonStyle(RemoteKeyButtonStyle())
    }

    private func textKey(_ title: String, accessibility: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 52)
        }
        .buttonStyle(RemoteKeyButtonStyle())
        .accessibilityLabel(accessibility)
    }
}

#Preview {
    ScrollView {
        TVRemoteCardView(
            configuration: DashboardTVRemoteConfiguration(
                title: "Family Room",
                tv: .init(kind: .samsung, remote: "remote.tv", mediaPlayer: "media_player.tv"),
                box: .init(kind: .xfinity, remote: "remote.xfinity")
            ),
            isAvailable: true,
            perform: { _ in }
        )
        .padding()
    }
}
