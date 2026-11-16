struct Starter {
    func start() {
        Task {
            print("started")
        }
    }
}

Starter().start()
