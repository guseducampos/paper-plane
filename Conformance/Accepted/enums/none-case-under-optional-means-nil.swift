enum Choice {
    case none
    case some
}
let first: Choice? = .none
let second: Choice? = Choice.none
print(first == nil, second == nil)
let plain: Int? = .none
let wrapped: Int? = .some(3)
print(plain == nil, wrapped ?? 0)
