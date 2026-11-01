var total = 0
struct Reader {
    func read() -> Int { total }
}
print(Reader().read())
