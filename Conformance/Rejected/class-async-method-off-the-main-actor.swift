final class Loader {
    var done = false

    func load() async {
        done = true
    }
}

print("never")
