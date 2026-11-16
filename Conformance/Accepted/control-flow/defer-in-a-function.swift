func work() {
    defer {
        print("cleanup")
    }
    print("working")
}
work()
