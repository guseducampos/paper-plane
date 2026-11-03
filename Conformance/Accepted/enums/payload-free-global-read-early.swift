enum Mode { case first, second }
func read() -> Mode { mode }
switch read() {
case .first: print("first")
case .second: print("second")
}
let mode = Mode.second
