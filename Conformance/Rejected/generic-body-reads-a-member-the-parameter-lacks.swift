struct Wrapper<T> {
    let value: T

    func size() -> Int {
        value.count
    }
}

let wrapper: Wrapper<[Int]> = Wrapper(value: [1, 2])
print(wrapper.size())
