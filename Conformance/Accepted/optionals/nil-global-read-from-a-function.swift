let name: String? = nil

func read() -> String {
    name ?? "none"
}

print(read())
