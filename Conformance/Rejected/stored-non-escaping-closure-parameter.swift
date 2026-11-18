struct Runner {
    let action: () -> Void

    init(action: () -> Void) {
        self.action = action
    }
}

let runner = Runner { print("ran") }
runner.action()
