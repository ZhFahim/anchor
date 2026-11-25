import AppIntents
import Foundation

/// Opens one of the app's links where a widget can't use Link: small widgets and controls. Part of the app and the
/// widget extension, so the system runs it inside the app, which opens the link itself: `OpenURLIntent` opens only
/// universal links and drops `anchorwidget://` ones.
@available(iOS 16.0, *)
struct OpenLinkIntent: AppIntent {
    static var title: LocalizedStringResource = "shareOpenApp"
    static var isDiscoverable = false
    static var openAppWhenRun = true

    /// Set by the app at launch.
    @MainActor static var open: ((URL) -> Void)?

    @Parameter(title: "shareOpenApp") var link: URL

    init() {}

    init(_ link: URL) {
        self.link = link
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        Self.open?(link)
        return .result()
    }
}
