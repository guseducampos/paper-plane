final class Particle {
    var x = 0
    var velocity = 1
    var hits = 0
    var name = "p"
    var history: [Int] = []
}

final class World {
    var particles: [Particle] = []
    var ticks = 0

    init(count: Int) {
        for index in 0..<count {
            let particle = Particle()
            particle.velocity = index % 7 + 1
            particles.append(particle)
        }
    }

    func step() {
        for particle in particles {
            particle.x += particle.velocity
            if particle.x > 1000 {
                particle.x -= 1000
                particle.hits += 1
            }
        }
        ticks += 1
    }
}

let world = World(count: 100)
for _ in 0..<100_000 {
    world.step()
}
var total = 0
for particle in world.particles {
    total += particle.hits + particle.x
}
print(world.ticks, total)
