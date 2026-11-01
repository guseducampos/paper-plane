func command(_ text: String) -> Int {
    switch text {
    case "start":
        return 1
    case "stop", "halt":
        return 2
    case "":
        return 3
    case "Start":
        return 4
    default:
        return 0
    }
}
for text in ["start", "stop", "halt", "", "Start", "START", "starting", " start"] {
    print("[\(text)]", command(text))
}
func loop() {
    var visited = ""
    for word in ["a", "skip", "b", "end", "c"] {
        switch word {
        case "skip":
            continue
        case "end":
            break
        default:
            visited += word
        }
        visited += "."
    }
    print(visited)
}
loop()
let label = "x"
switch label {
case "y":
    print("y")
default:
    print("default for \(label)")
}
