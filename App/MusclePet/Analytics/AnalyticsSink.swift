import Foundation
import OSLog
import TelemetryDeck

/// Where analytics events go: TelemetryDeck in the app, a recorder in tests.
@MainActor
protocol AnalyticsSink: AnyObject {
    func send(_ event: AnalyticsEvent)
}

/// Only writes events to the system log (no App ID, previews, tests).
final class LogSink: AnalyticsSink {
    private static let log = Logger(subsystem: "app.musclepet.MusclePet", category: "analytics")

    func send(_ event: AnalyticsEvent) {
        Self.log.debug("\(event.name, privacy: .public) \(event.parameters, privacy: .public)")
    }
}

/// Anonymous TelemetryDeck signals: a random install hash, no advertising ID, no tracking prompt.
final class TelemetryDeckSink: AnalyticsSink {
    private let log = LogSink()

    init(appID: String) {
        TelemetryDeck.initialize(config: Self.makeConfig(appID: appID))
    }

    /// Only our own events (design §12.1 plus water, plan 7) leave the phone: the SDK's own "session started"
    /// and "new install" signals are off (the privacy policy promises exactly that).
    static func makeConfig(appID: String) -> TelemetryDeck.Config {
        let config = TelemetryDeck.Config(appID: appID)
        config.sendNewSessionBeganSignal = false
        config.sessionStatsEnabled = false
        return config
    }

    func send(_ event: AnalyticsEvent) {
        log.send(event)
        TelemetryDeck.signal(event.name, parameters: event.parameters)
    }
}

enum Analytics {
    /// TelemetryDeck when the build has an App ID (`TELEMETRYDECK_APP_ID`), otherwise the log only.
    @MainActor
    static func makeSink(bundle: Bundle = .main) -> AnalyticsSink {
        let appID = (bundle.object(forInfoDictionaryKey: "TelemetryDeckAppID") as? String)?
            .trimmingCharacters(in: .whitespaces) ?? ""
        return appID.isEmpty ? LogSink() : TelemetryDeckSink(appID: appID)
    }
}
