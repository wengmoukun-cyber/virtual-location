import Foundation

/// Free-Apple-ID variant: iCloud key-value sync needs the ubiquity
/// entitlement, which a free Personal Team cannot sign, so favorites stay
/// local to this device. The merge helpers remain because `FavoriteList`
/// still uses them for its removed-favorites bookkeeping.
@MainActor
enum FavoriteSync {
    static var isOn: Bool { false }

    static func start(_ list: FavoriteList) {}

    static func turnedOn(_ list: FavoriteList) {}

    static func turnedOff() {}

    static func push(_ items: [Favorite]) {}

    /// This device's favorites first, then those only in the other list. The
    /// same favorite on both sides, by id or by place and name, appears once.
    static func merge(_ local: [Favorite], _ remote: [Favorite]) -> [Favorite] {
        var result = local
        for favorite in remote where !result.contains(where: { same($0, favorite) }) {
            result.append(favorite)
        }
        return result
    }

    static func same(_ a: Favorite, _ b: Favorite) -> Bool {
        a.id == b.id || (a.name == b.name && a.coordinate.distance(to: b.coordinate) < 1)
    }
}
