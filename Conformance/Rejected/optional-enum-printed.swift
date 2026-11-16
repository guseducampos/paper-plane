enum Stage {
    case parse, run
}

let stage: Stage? = .parse
print(String(describing: stage))
