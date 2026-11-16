enum Stage: Hashable {
    case parse, run
}

let stages: Set<Stage> = [.parse]
print("stages \(stages)")
