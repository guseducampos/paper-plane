struct Weather: Identifiable,
    Decodable {
    let id: Int
}

print(Weather(id: 1).id)
