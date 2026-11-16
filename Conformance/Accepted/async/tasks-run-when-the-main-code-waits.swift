@MainActor
func step(_ label: String, after milliseconds: Int) async {
    try? await Task.sleep(for: .milliseconds(milliseconds))
    print(label)
}

let slow = Task { await step("slow", after: 150) }
let fast = Task {
    print("fast starts")
    await step("fast", after: 20)
}
print("created")
await Task.yield()
print("yielded")
try await Task.sleep(for: .milliseconds(400))
print("end")
