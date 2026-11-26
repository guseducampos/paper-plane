let greeting = "hi"

extension String {
    var greeted: String { greeting + " " + self }
}
print("ann".greeted)
