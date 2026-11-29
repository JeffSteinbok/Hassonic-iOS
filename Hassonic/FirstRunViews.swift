import SwiftUI
import UIKit

/// Shown after signing in when Home Assistant has no dashboard file and none
/// has ever loaded (`AppConfigurationLoader.isDashboardMissing`): what's
/// missing, where it goes, and a starter made from the user's own devices.
struct NoDashboardView: View {
    let onLookAround: () -> Void

    @EnvironmentObject private var haClient: HAWebSocketClient
    @EnvironmentObject private var loader: AppConfigurationLoader
    @EnvironmentObject private var router: AppRouter
    @State private var isShowingStarter = false

    private var fileName: String { AppConstants.configFileName }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: "doc.badge.plus")
                            .font(.system(size: 44))
                            .foregroundStyle(.tint)
                            .accessibilityHidden(true)
                        Text("No dashboard found")
                            .font(.largeTitle.bold())
                        Text("You're signed in, but Home Assistant has no file at **/local/\(fileName)**. That file decides what \(AppIdentity.name) shows: which pages, lights, thermostats and speakers.")
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        step(1, "Make a starter dashboard below. It lists your own lights, thermostats, covers, people and speakers.")
                        step(2, "In Home Assistant, open your config folder with the File editor, Studio Code Server or Samba add-on.")
                        step(3, "Make a folder called **www** next to configuration.yaml if there isn't one, then restart Home Assistant (it only serves www folders it saw at startup).")
                        step(4, "Save the starter as **/config/www/\(fileName)**, making its folder if needed, then tap Check Again.")
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14))

                    VStack(spacing: 12) {
                        Button {
                            isShowingStarter = true
                        } label: {
                            Label("Make a Starter Dashboard", systemImage: "wand.and.stars")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("makeStarterDashboard")

                        Button {
                            Task { await loader.refresh(baseURLString: haClient.baseURLString, accessToken: haClient.accessToken) }
                        } label: {
                            HStack {
                                if loader.isRefreshing { ProgressView() }
                                Text("Check Again")
                            }
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                        }
                        .buttonStyle(.bordered)
                        .disabled(loader.isRefreshing)
                    }
                    .controlSize(.large)

                    VStack(alignment: .leading, spacing: 12) {
                        Link(destination: AppIdentity.setupGuideURL) {
                            Label("Setup guide", systemImage: "book")
                        }
                        Button {
                            router.presentedSheet = .settings
                        } label: {
                            Label("Use a different file name", systemImage: "gearshape")
                        }
                        Button(action: onLookAround) {
                            Label("Look around with an example first", systemImage: "eye")
                        }
                    }
                    .font(.subheadline)

                    if let message = loader.errorMessage {
                        Text(message)
                            .font(.footnote.monospaced())
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                }
                .frame(maxWidth: 560, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.vertical, 24)
                .frame(maxWidth: .infinity)
            }
            .refreshable {
                await loader.refresh(baseURLString: haClient.baseURLString, accessToken: haClient.accessToken)
            }
            .sheet(isPresented: $isShowingStarter) {
                StarterConfigView()
            }
            #if DEBUG && targetEnvironment(simulator)
            .onAppear { if DemoMode.openSheet == "starter" { isShowingStarter = true } }
            #endif
        }
    }

    private func step(_ number: Int, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("\(number)")
                .font(.subheadline.bold())
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Circle().fill(.tint))
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// The starter dashboard for what's on Home Assistant right now, to copy or
/// share (as a file, so it can go straight to Files or a Mac).
struct StarterConfigView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var haClient: HAWebSocketClient
    @State private var didCopy = false

    private var fileName: String { AppConstants.configFileName }
    private var starter: StarterConfig { StarterConfig.make(from: haClient.entities, fileName: fileName) }

    var body: some View {
        let starter = starter
        NavigationStack {
            List {
                Section {
                    Text(starter.summary)
                        .accessibilityIdentifier("starterSummary")
                } header: {
                    Text("Found on your Home Assistant")
                } footer: {
                    Text("Save it as /config/www/\(fileName), making its folder if needed. Home Assistant serves it to the app at /local/\(fileName).")
                }

                Section {
                    Button {
                        UIPasteboard.general.string = starter.yaml
                        didCopy = true
                    } label: {
                        Label(didCopy ? "Copied" : "Copy", systemImage: didCopy ? "checkmark" : "doc.on.doc")
                    }
                    if let file = Self.write(starter.yaml, named: fileName) {
                        ShareLink(item: file) {
                            Label("Share as \((fileName as NSString).lastPathComponent)", systemImage: "square.and.arrow.up")
                        }
                    }
                    Link(destination: AppIdentity.setupGuideURL) {
                        Label("How to put it in /config/www", systemImage: "book")
                    }
                }

                Section("\(fileName)") {
                    ScrollView(.horizontal) {
                        Text(starter.yaml)
                            .font(.caption.monospaced())
                            .textSelection(.enabled)
                            .fixedSize()
                            .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Starter Dashboard")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    /// A temporary file to share, so it arrives with the right name.
    private static func write(_ yaml: String, named fileName: String) -> URL? {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent((fileName as NSString).lastPathComponent)
        do {
            try yaml.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }
}

/// Across the top of every page while the demo runs, so nobody mistakes the
/// made-up household for their own.
struct DemoBanner: View {
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "sparkles")
                .accessibilityHidden(true)
            Text("Demo: a made-up home")
                .font(.footnote.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 8)
            Button("Exit Demo", action: DemoMode.stop)
                .font(.footnote.weight(.bold))
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .controlSize(.mini)
                .accessibilityIdentifier("exitDemo")
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.indigo.gradient, ignoresSafeAreaEdges: .top)
        .tint(.white.opacity(0.25))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("demoBanner")
    }
}
