import SwiftUI

enum LoadError: Error {
    case empty
}

func fail(_ code: URLError.Code) throws {
    throw URLError(code)
}

let codes: [URLError.Code] = [.notConnectedToInternet, .badServerResponse, .cancelled, .timedOut]
for code in codes {
    do {
        try fail(code)
    } catch let error as URLError where error.code == .notConnectedToInternet {
        print("offline")
    } catch let error as URLError {
        print("url error", error.code == .cancelled, error.code == .timedOut)
    } catch {
        print("other")
    }
}

let errors: [Error] = [URLError(.badURL), LoadError.empty]
for error in errors {
    print(error is URLError, error is LoadError, (error as? URLError)?.code == .badURL)
}
