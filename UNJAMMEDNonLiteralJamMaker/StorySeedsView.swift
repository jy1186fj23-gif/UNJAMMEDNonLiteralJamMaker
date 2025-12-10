import SwiftUI

struct StorySeedsView: View {

    struct Seed: Identifiable, Equatable {
        let id = UUID()
        let text: String
        var glow: Bool = false
    }

    @State private var seeds: [Seed] = [
        Seed(text: "A jar humming in moonlight"),
        Seed(text: "A flavor that remembers you"),
        Seed(text: "Silent cherries"),
        Seed(text: "Echoes inside glass")
    ]

    @State private var newSeed = ""
    @State private var previewPulse = false

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {

            Text("Story Seeds")
                .font(.system(size: 30, weight: .bold))
                .foregroundColor(.white)

            inputRow

            ScrollView {
                VStack(spacing: 14) {
                    ForEach(seeds) { seed in
                        seedRow(seed)
                    }
                }
                .padding(.top, 10)
            }

            Spacer()
        }
        .padding(24)
        .onReceive(NotificationCenter.default.publisher(for: .jamInfuse)) { _ in
            infuse()
        }
        .onReceive(NotificationCenter.default.publisher(for: .cleanWorkspace)) { _ in
            cleanup()
        }
        .onReceive(NotificationCenter.default.publisher(for: .soundlessPreview)) { _ in
            preview()
        }
        .onReceive(NotificationCenter.default.publisher(for: .colorRebalance)) { _ in
            rebalance()
        }
    }

    // MARK: UI

    var inputRow: some View {
        HStack {
            TextField("Add new seed...", text: $newSeed)
                .textFieldStyle(.roundedBorder)

            Button("Add") {
                addSeed()
            }
            .foregroundColor(.black)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.white)
            .cornerRadius(12)
        }
    }

    func seedRow(_ seed: Seed) -> some View {
        HStack {
            Text(seed.text)
                .foregroundColor(.white)
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color.white.opacity(0.06))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(Color.white.opacity(seed.glow ? 0.8 : 0), lineWidth: 2)
                                .animation(.easeInOut(duration: 0.6), value: seed.glow)
                        )
                )
        }
    }

    // MARK: Logic

    func addSeed() {
        guard !newSeed.isEmpty else { return }
        seeds.append(Seed(text: newSeed))
        newSeed = ""
    }

    func infuse() {
        let pool = [
            "A whisper in the preserved dark",
            "Something trapped inside sweetness",
            "A drifting memory in syrup",
            "Glass that remembers sunlight",
            "A quiet orchard dream"
        ]
        seeds.append(Seed(text: pool.randomElement()!))
    }

    func cleanup() {
        seeds.removeAll()
        previewPulse = false
    }

    func preview() {
        previewPulse.toggle()
        for i in seeds.indices {
            seeds[i].glow = previewPulse
        }
    }

    func rebalance() {
        for i in seeds.indices {
            if seeds[i].text.count > 22 {
                seeds[i].glow = true
            } else {
                seeds[i].glow = false
            }
        }
    }
}


#Preview {
    StorySeedsView()
}
