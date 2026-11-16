class Node {
    let name: String
    var children: [Node] = []
    var parent: Node?

    init(name: String) {
        self.name = name
    }

    func add(_ child: Node) {
        children.append(child)
        child.parent = self
    }

    var depth: Int {
        var level = 0
        var current = parent
        while let node = current {
            level += 1
            current = node.parent
        }
        return level
    }
}

struct Holder {
    var node: Node
    var tag: Int
}

let root = Node(name: "root")
let a = Node(name: "a")
let b = Node(name: "b")
root.add(a)
a.add(b)
print(b.depth, a.depth, root.depth)
print(root.children.map { $0.name }, a.children.count)
print(b.parent?.name ?? "none", root.parent?.name ?? "none")

var holder = Holder(node: a, tag: 1)
var copy = holder
copy.tag = 2
copy.node.children.append(Node(name: "c"))
print(holder.tag, copy.tag, holder.node.children.count, a.children.count)
print(holder.node === copy.node)

var nodes = [root, a, b]
nodes[0] = b
print(nodes.map(\.name), nodes[0] === b)
let found = nodes.first { $0.name == "a" }
found?.children.removeAll()
print(a.children.count)
