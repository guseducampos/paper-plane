struct Story {
    let title: String
}

enum LoadState<Value> {
    case idle
    case loading
    case loaded(Value)
    case failed(String)

    var value: Value? {
        if case .loaded(let value) = self {
            return value
        }
        return nil
    }

    var isLoading: Bool {
        switch self {
        case .loading: true
        default: false
        }
    }
}

func describe(_ state: LoadState<[Story]>) -> String {
    switch state {
    case .idle: "idle"
    case .loading: "loading"
    case .loaded(let stories): "loaded \(stories.map(\.title).joined(separator: ", "))"
    case .failed(let message): "failed \(message)"
    }
}

var stories: LoadState<[Story]> = .idle
print(describe(stories))
stories = .loading
print(describe(stories), stories.isLoading)
stories = .loaded([Story(title: "Swift"), Story(title: "Rust")])
print(describe(stories), stories.value?.count ?? 0)

var total: LoadState<Int> = .loaded(3)
if case .loaded(let number) = total {
    print(number + 1)
}
total = .failed("offline")
print(total.value == nil, total.isLoading)

var states: [LoadState<Int>] = [.idle, .loaded(7), .failed("x")]
states.append(.loaded(9))
print(states.compactMap(\.value))
