var values: [Int]? = [1, 2]
print("before")
values?[0] = values!.count
print(values ?? [])
