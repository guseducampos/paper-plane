enum LoadError: Error {
    case offline
    case badStatus(Int)
    case timedOut(seconds: Double, retry: Bool)
}

func load(_ step: Int) throws -> String {
    print("load \(step)")
    if step == 1 {
        throw LoadError.offline
    }
    if step == 2 {
        throw LoadError.badStatus(404)
    }
    if step == 3 {
        throw LoadError.timedOut(seconds: 2.5, retry: true)
    }
    return "page \(step)"
}

for step in 0...3 {
    do {
        let page = try load(step)
        print("got", page)
    } catch LoadError.offline {
        print("offline")
    } catch LoadError.badStatus(let code) where code >= 500 {
        print("server", code)
    } catch LoadError.badStatus(let code) {
        print("client", code)
    } catch {
        print("other", error)
    }
}

do {
    _ = try load(2)
} catch let error as LoadError {
    print("as", error)
}

do {
    _ = try load(1)
} catch is LoadError {
    print("is LoadError")
}

let value = try? load(1)
print(value == nil)
print(try? load(4))
if let page = try? load(5) {
    print(page)
}
print((try? load(2)) ?? "fallback")
