final class Resource {
    var name = "file"

    deinit {
        print("closed")
    }
}

print(Resource().name)
