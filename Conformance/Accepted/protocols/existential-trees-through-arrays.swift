protocol Node {
    var weight: Int { get }
    var children: [any Node] { get }
}

extension Node {
    func total() -> Int {
        var sum = weight
        for child in children {
            sum += child.total()
        }
        return sum
    }
}

struct Leaf: Node {
    let weight: Int
    var children: [any Node] { [] }
}

struct Branch: Node {
    let weight: Int
    let children: [any Node]
}

let tree = Branch(weight: 1, children: [Leaf(weight: 2), Branch(weight: 3, children: [Leaf(weight: 4), Leaf(weight: 5)])])
print(tree.total(), tree.children.count, tree.children[1].children.count)
let root: any Node = tree
print(root.total(), root.weight)
