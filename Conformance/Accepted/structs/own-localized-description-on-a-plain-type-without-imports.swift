struct Banner {
    let text: String
    var localizedDescription: String { "Banner: \(text)" }
}

print(Banner(text: "Hello").localizedDescription)
