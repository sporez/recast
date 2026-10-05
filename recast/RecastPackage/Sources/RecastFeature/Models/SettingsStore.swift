import Foundation
import Observation

/// App-wide user preferences. Changes save automatically and are observed directly
/// by views, replacing per-screen load()/save() calls and change notifications.
@MainActor
@Observable
final class SettingsStore {
    static let shared = SettingsStore()

    var discover: DiscoverSettings {
        didSet {
            if discover != oldValue {
                discover.save(to: defaults)
            }
        }
    }

    var spoilers: SpoilerSettings {
        didSet {
            if spoilers != oldValue {
                spoilers.save(to: defaults)
            }
        }
    }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.discover = DiscoverSettings.load(from: defaults)
        self.spoilers = SpoilerSettings.load(from: defaults)
    }
}
