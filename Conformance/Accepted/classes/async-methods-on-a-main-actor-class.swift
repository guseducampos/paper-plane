@MainActor
final class Loader {
    var log: [String] = []
    var isLoading = false

    func load(_ name: String, delay: Int) async {
        isLoading = true
        log.append("start \(name)")
        try? await Task.sleep(for: .milliseconds(delay))
        log.append("end \(name)")
        isLoading = false
    }
}

let loader = Loader()
await loader.load("a", delay: 10)
print(loader.log, loader.isLoading)
Task {
    await loader.load("b", delay: 40)
}
try? await Task.sleep(for: .milliseconds(10))
print(loader.isLoading)
try? await Task.sleep(for: .milliseconds(100))
print(loader.log, loader.isLoading)
