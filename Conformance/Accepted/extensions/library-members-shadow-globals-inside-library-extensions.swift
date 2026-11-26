let count = 3

func uppercased(_ text: String) -> String {
    "global " + text
}

extension String {
    var tripled: String { String(repeating: self, count: count) }
    var loud: String { uppercased() }

    func padded(count: Int) -> String {
        String(repeating: " ", count: count) + self
    }

    func doubledWithLocal() -> String {
        let count = 2
        return String(repeating: self, count: count)
    }

    func announce() {
        print("announce", self)
    }
}

extension Int {
    var describedLength: Int { "\(self)".count }
}

print("ab".tripled, "ab".loud, "ab".padded(count: 2), "ab".doubledWithLocal())
"x".announce()
print(12345.describedLength, count)
