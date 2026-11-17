struct Factory<T> {
    func make() -> T {
        T()
    }
}

let factory: Factory<Int> = Factory()
print(factory.make())
