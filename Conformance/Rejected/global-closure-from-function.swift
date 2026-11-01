let action: () -> Int = { 1 }
func run() -> Int { action() }
print(run())
