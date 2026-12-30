import CoreLocation
import Foundation
import UIKit

/// Free-Apple-ID variant: Live Activities need a widget extension to render,
/// which this build does not ship, so every call is a no-op. The one piece of
/// upstream behavior kept is clearing the quick-action state when the app
/// terminates, since the simulated location ends with the process.
@MainActor
final class LiveActivityController {
    init(freshFor: TimeInterval) {
        _ = NotificationCenter.default.addObserver(
            forName: UIApplication.willTerminateNotification, object: nil, queue: nil
        ) { _ in
            MainActor.assumeIsolated {
                WidgetSync.clearActive()
                FavoriteUsage.end()
            }
        }
    }

    #if DEBUG
    func showDemo(name: String, coordinate: String, startedAt: Date) async {}
    #endif

    func show(
        name: String, at c: CLLocationCoordinate2D, connecting: Bool, reconnecting: Bool, set: Int, startedAt: Date
    ) {}

    func markStale(after seconds: TimeInterval) {}

    func keepFresh() {}

    func end() {}

    func waitForEnd() async {}
}
