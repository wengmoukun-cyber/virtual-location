import CoreLocation
import Foundation

/// Free-Apple-ID variant: there is no widget extension and no app group
/// (a free Personal Team cannot sign either), so this keeps the upstream
/// call sites compiling and only refreshes the Home Screen quick actions,
/// which need no entitlement.
@MainActor
enum WidgetSync {
    static let freshFor: TimeInterval = 3600

    static func setActive(name: String, at c: CLLocationCoordinate2D, since: Date) {
        refreshQuickActions()
    }

    static func markStale(after seconds: TimeInterval) {}

    static func keepFresh() {}

    static func clearActive() {
        refreshQuickActions()
    }

    static func setFavorites(_ favorites: [Favorite]) {
        refreshQuickActions()
    }

    private static func refreshQuickActions() {
        // Deferred: the session calls this from its own init, and the quick
        // actions read the session.
        Task { @MainActor in QuickActions.refresh() }
    }

    /// A tap on a favorite link: show it on the map and set it.
    static func open(_ url: URL) {
        guard url.scheme == "locsim", url.host == "favorite", let id = UUID(uuidString: url.lastPathComponent),
              let favorite = FavoriteList.shared.items.first(where: { $0.id == id }) else { return }
        ExternalRequests.shared.post(
            .set(latitude: favorite.coordinate.latitude, longitude: favorite.coordinate.longitude, name: favorite.name))
    }
}
