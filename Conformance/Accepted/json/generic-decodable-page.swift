import SwiftUI

struct Story: Decodable {
    let id: Int
    let title: String
}

struct Page<Item: Decodable>: Decodable {
    let hits: [Item]
    let page: Int
}

struct Tag: Decodable {
    let name: String
}

let stories = Data("{\"hits\": [{\"id\": 1, \"title\": \"Swift\"}, {\"id\": 2, \"title\": \"Rust\"}], \"page\": 0}".utf8)
let tags = Data("{\"hits\": [{\"name\": \"news\"}], \"page\": 3}".utf8)
do {
    let page = try JSONDecoder().decode(Page<Story>.self, from: stories)
    print(page.page, page.hits.map(\.title))
    let tagPage = try JSONDecoder().decode(Page<Tag>.self, from: tags)
    print(tagPage.page, tagPage.hits.map(\.name))
    let broken = try JSONDecoder().decode(Page<Tag>.self, from: stories)
    print(broken.hits.count)
} catch {
    print("failed to decode")
}
