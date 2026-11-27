struct ServerError: Error {
    var localizedDescription: String { "Server is down" }
}

print(ServerError().localizedDescription)
