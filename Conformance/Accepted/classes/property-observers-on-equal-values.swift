import SwiftUI

@Observable
final class Model {
    var count = 1 {
        willSet { print("model will", newValue) }
        didSet { print("model did", oldValue, count) }
    }
    var name = "same" {
        didSet { print("name did") }
    }
}

final class Plain {
    var count = 1 {
        willSet { print("plain will", newValue) }
        didSet { print("plain did", oldValue, count) }
    }
}

struct Value {
    var count = 1 {
        didSet { print("value did", oldValue, count) }
    }
}

let model = Model()
let modelCount = model.count
model.count = modelCount
model.name = "same"
model.name = "same"
let plain = Plain()
let plainCount = plain.count
plain.count = plainCount
var value = Value()
let valueCount = value.count
value.count = valueCount
