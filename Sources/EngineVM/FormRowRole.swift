enum FormRowRole {
    case outside
    case group
    case passThrough

    func placesRows(atArgument position: Int) -> Bool {
        switch self {
        case .outside: false
        case .group: true
        case .passThrough: position == 0
        }
    }
}
