struct Failure: Error {}
protocol Loader { func load() -> Int }
extension Loader {
    func load() throws -> Int { throw Failure() }
}
let skip = 0
struct Thing: Loader {}
let loader: any Loader = Thing()
print(loader.load())
