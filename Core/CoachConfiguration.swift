import Foundation

/// The sample runs entirely with the local rules. It never reads provider
/// credentials from a developer's shell or from the app's environment.
enum CoachConfiguration {
    static let endpoint: URL? = nil
    static let apiKey: String? = nil
}
