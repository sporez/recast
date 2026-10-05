import OSLog

/// App loggers. Interpolated values are private by default, so IDs, paths and error
/// details are redacted in release logs unless explicitly marked `.public`.
enum Log {
    private static let subsystem = "com.sporez.recast"

    static let network = Logger(subsystem: subsystem, category: "network")
    static let auth = Logger(subsystem: subsystem, category: "auth")
    static let cache = Logger(subsystem: subsystem, category: "cache")
    static let settings = Logger(subsystem: subsystem, category: "settings")
    static let data = Logger(subsystem: subsystem, category: "data")
}
