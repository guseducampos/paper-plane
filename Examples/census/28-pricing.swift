import SwiftUI

struct Plan: Identifiable {
    let id = UUID()
    let name: String
    let price: Int
    let features: [String]
    let highlighted: Bool
}

struct PlanCard: View {
    let plan: Plan
    let yearly: Bool

    var body: some View {
        VStack(spacing: 12) {
            Text(plan.name).font(.headline)
            Text("$\(yearly ? plan.price * 10 : plan.price)")
                .font(.system(size: 36, weight: .bold))
            Text(yearly ? "per year" : "per month").font(.caption)
            Divider()
            VStack(alignment: .leading, spacing: 6) {
                ForEach(plan.features, id: \.self) { feature in
                    Label(feature, systemImage: "checkmark")
                        .font(.subheadline)
                }
            }
            Button("Choose \(plan.name)") {}
                .buttonStyle(.borderedProminent)
        }
        .padding()
        .frame(width: 200)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(plan.highlighted ? Color.blue : Color.gray.opacity(0.3), lineWidth: plan.highlighted ? 3 : 1)
        )
    }
}

struct ContentView: View {
    @State private var yearly = false

    let plans = [
        Plan(name: "Free", price: 0, features: ["1 project", "Community support"], highlighted: false),
        Plan(name: "Pro", price: 12, features: ["Unlimited projects", "Email support", "Analytics"], highlighted: true),
        Plan(name: "Team", price: 30, features: ["Everything in Pro", "SSO", "Audit log"], highlighted: false)
    ]

    var body: some View {
        VStack(spacing: 20) {
            Text("Pricing").font(.largeTitle).bold()
            Toggle("Billed yearly (2 months free)", isOn: $yearly)
                .toggleStyle(.switch)
                .frame(maxWidth: 320)
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 16) {
                    ForEach(plans) { plan in
                        PlanCard(plan: plan, yearly: yearly)
                    }
                }
                .padding()
            }
        }
    }
}
