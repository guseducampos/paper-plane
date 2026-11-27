enum Loader {
    enum Problem: Error {
        case offline
        case badStatus(Int)
    }
}

func load(_ step: Int) throws -> String {
    switch step {
    case 0: throw Loader.Problem.offline
    case 1: throw Loader.Problem.badStatus(404)
    default: return "loaded"
    }
}

for step in 0..<3 {
    do {
        print(try load(step))
    } catch Loader.Problem.offline {
        print("offline")
    } catch Loader.Problem.badStatus(let code) where code >= 400 {
        print("status", code)
    } catch {
        print("other")
    }
}
