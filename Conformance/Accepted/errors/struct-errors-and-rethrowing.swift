struct ValidationError: Error {
    let message: String
    let field: String?
}

enum Stage: Error {
    case parse
    case check
}

func validate(_ name: String) throws {
    guard !name.isEmpty else {
        throw ValidationError(message: "Name is empty", field: "name")
    }
    if name.count > 5 {
        throw ValidationError(message: "Name is long", field: nil)
    }
    print("valid", name)
}

func check(_ names: [String]) throws -> Int {
    var count = 0
    for name in names {
        do {
            try validate(name)
            count += 1
        } catch let error as ValidationError where error.field == nil {
            print("skipping", error.message)
        }
    }
    return count
}

func wrapped(_ names: [String]) throws -> Int {
    do {
        return try check(names)
    } catch {
        print("rethrowing", error)
        throw error
    }
}

func stage(_ fail: Bool) throws -> Int {
    if fail { throw Stage.check }
    return 7
}

func sum() throws -> Int {
    let first = try stage(false)
    let second = try stage(false) + first * 2
    return second + (try stage(false))
}

print(try wrapped(["Ada", "Grace", "Bartholomew"]))
do {
    print(try wrapped(["Ada", ""]))
} catch let error as ValidationError {
    print("caught", error, error.message, error.field ?? "none")
} catch {
    print("unexpected", error)
}
print(try sum())
do {
    print(try stage(true))
} catch Stage.parse, Stage.check {
    print("stage failed")
}
let errors: [Error] = [Stage.parse, ValidationError(message: "m", field: nil)]
print(errors.count)
var last: Error? = nil
print(last == nil)
last = Stage.check
if let last {
    print("last", last)
}
