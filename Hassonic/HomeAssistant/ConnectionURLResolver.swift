import Foundation

/// Picks between the internal (home network) and external (remote/Nabu Casa)
/// Home Assistant URL by asking the internal one: if it answers within two
/// seconds, it's used; otherwise the external one is.
///
/// This used to try the current Wi-Fi name first, but reading it needs
/// Location permission, which the app never asks for, so it always came back
/// empty and fell through to the probe anyway.
enum ConnectionURLResolver {
    /// `probe` has a real default but is injectable so this logic can be
    /// tested without touching the network.
    static func resolve(
        externalURLString: String,
        internalURLString: String,
        probe: (URL) async -> Bool = defaultProbe
    ) async -> String {
        guard !internalURLString.isEmpty, let internalURL = URL(string: internalURLString) else {
            return externalURLString
        }
        return await probe(internalURL) ? internalURLString : externalURLString
    }

    /// Any HTTP response at all — even 401 unauthenticated — means the
    /// server answered, which is all that matters here (auth happens later).
    private static func defaultProbe(_ baseURL: URL) async -> Bool {
        var request = URLRequest(url: baseURL.appendingPathComponent("api/"))
        request.timeoutInterval = 2
        guard let (_, response) = try? await URLSession.shared.data(for: request) else { return false }
        return response is HTTPURLResponse
    }
}
