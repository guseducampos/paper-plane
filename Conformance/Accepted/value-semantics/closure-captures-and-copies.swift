struct State {
    var count: Int
    var log: [String]
}
func run() {
    var state = State(count: 0, log: [])
    let bump = {
        state.count += 1
        state.log.append("bump")
    }
    let before = state
    bump()
    bump()
    print(state.count, state.log)
    print(before.count, before.log)
    let copy = state
    bump()
    print(state.count, copy.count)
    var array = [1, 2]
    let readArray = { array.count }
    let arrayCopy = array
    array.append(3)
    print(readArray(), arrayCopy.count)
    let reader = { copy.count }
    state.count = 1000
    print(reader())
    var captured = State(count: 1, log: [])
    let makeBumper: () -> () -> Int = {
        var inner = captured
        return {
            inner.count += 1
            return inner.count
        }
    }
    let bumper = makeBumper()
    print(bumper(), bumper(), captured.count)
    captured.count = 50
    print(bumper(), captured.count)
}
run()
