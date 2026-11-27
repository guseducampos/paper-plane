import SwiftUI

struct AppError: LocalizedError {
    let errorDescription: String?
}

struct VarError: LocalizedError {
    var errorDescription: String?
    var recoverySuggestion: String?
    var helpAnchor: String?
}

struct Reasoned: LocalizedError {
    var errorDescription: String? { "Described." }
    var failureReason: String? { "Because." }
    var recoverySuggestion: String? { "Retry." }
}

struct Suggesting: LocalizedError {
    var errorDescription: String? { nil }
    var recoverySuggestion: String? { "Retry." }
    var helpAnchor: String? { "help" }
}

do { throw AppError(errorDescription: "Disk full.") } catch { print(error.localizedDescription) }
print(AppError(errorDescription: "Direct.").localizedDescription)
do { throw AppError(errorDescription: nil) } catch { print(error.localizedDescription) }
do { throw VarError(errorDescription: "Var.", recoverySuggestion: "Fix.", helpAnchor: "a") } catch { print(error.localizedDescription) }
do { throw VarError(errorDescription: nil, recoverySuggestion: "Fix.", helpAnchor: "a") } catch { print(error.localizedDescription) }
print(VarError(errorDescription: nil, recoverySuggestion: nil, helpAnchor: nil).localizedDescription)
do { throw Suggesting() } catch { print(error.localizedDescription) }
do { throw Reasoned() } catch { print(error.localizedDescription) }
