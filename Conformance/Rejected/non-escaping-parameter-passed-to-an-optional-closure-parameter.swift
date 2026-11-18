func run(_ action: (() -> Void)?) { action?() }
func wrap(_ body: () -> Void) { run(body) }
wrap { print("hi") }
