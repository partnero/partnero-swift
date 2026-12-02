import Foundation

struct Configuration: Sendable, Equatable {
    static let defaultBaseURL = URL(string: "https://app.partnero.com")!
    static let defaultReferralParameter = "aff"

    let programId: String
    let baseURL: URL
    let referralParameter: String
    /// The wrapper SDK and version, such as `partnero-flutter/0.1.0`, added to the User-Agent.
    let wrapper: String?

    init(
        programId: String,
        baseURL: URL = Configuration.defaultBaseURL,
        referralParameter: String = Configuration.defaultReferralParameter,
        wrapper: String? = nil
    ) {
        self.programId = programId.trimmingCharacters(in: .whitespacesAndNewlines)
        self.baseURL = baseURL
        self.referralParameter = referralParameter.trimmingCharacters(in: .whitespacesAndNewlines)
        self.wrapper = wrapper
    }
}
