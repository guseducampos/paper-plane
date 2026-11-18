struct Runner {
    let action: () -> Void
}

func make(_ action: () -> Void) -> Runner {
    Runner(action: action)
}

make { print("ran") }.action()
