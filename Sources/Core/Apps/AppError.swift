enum AppError: Error, Equatable {
    /// The latest release has no Mac app, or there is no release at all.
    case noApp
    case rateLimited, unavailable
    /// The file differs from the one the author published, or it is not a proper signed app.
    case damaged
    case needsNewerSystem(String)
    case cannotStore, cannotOpen, cannotDelete

    init(_ error: Error) {
        self =
            switch error {
            case let error as AppError: error
            case GitHubError.rateLimited: .rateLimited
            case GitHubError.notFound: .noApp
            default: .unavailable
            }
    }
}
