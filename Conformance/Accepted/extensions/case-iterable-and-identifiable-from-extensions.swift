enum Priority {
    case low, medium, high
}

extension Priority: CaseIterable {}

extension Priority: Identifiable {
    var id: String { "\(self)" }
}

struct Task {
    let title: String
    let priority: Priority
}

extension Task: Identifiable {
    var id: String { title }
}

final class Account {
    let number: Int
    init(number: Int) {
        self.number = number
    }
}

extension Account: Identifiable {
    var id: Int { number }
}

for priority in Priority.allCases {
    print(priority, priority.id)
}
let tasks = [Task(title: "write", priority: .high), Task(title: "read", priority: .low)]
print(tasks.map(\.id))
print(Account(number: 7).id)
