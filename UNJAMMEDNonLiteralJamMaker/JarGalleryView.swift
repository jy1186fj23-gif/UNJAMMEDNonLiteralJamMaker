import SwiftUI

struct JarGalleryView: View {

    // MARK: Model

    struct Jar: Identifiable {
        let id = UUID()
        var name: String
        var density: Double     // 0–1
        var tone: Double        // 0–1 color shift
        var textureScore: Double
        var glow: Bool = false
    }

    // MARK: State

    @State private var jars: [Jar] = [
        Jar(name: "Echo Berry", density: 0.7, tone: 0.45, textureScore: 0.8),
        Jar(name: "Silent Plum", density: 0.3, tone: 0.15, textureScore: 0.4),
        Jar(name: "Glass Drift", density: 0.9, tone: 0.88, textureScore: 0.95)
    ]

    @State private var newJarName = ""
    @State private var newDensity: Double = 0.5
    @State private var newTone: Double = 0.5

    // MARK: Body

    var body: some View {
        VStack(spacing: 26) {

            // Header
            Text("Jar Gallery")
                .font(.system(size: 30, weight: .bold))
                .foregroundColor(.white)
                .padding(.top, 4)

            // Create New Jar
            creationBlock

            Divider().background(Color.white.opacity(0.15))

            // List of jars
            ScrollView {
                LazyVStack(spacing: 20) {
                    ForEach(jars) { jar in
                        jarRow(jar)
                    }
                }
                .padding(.top, 8)
            }

            Spacer()

        }
        .padding(.horizontal, 24)
        .onReceive(NotificationCenter.default.publisher(for: .jamInfuse)) { _ in
            infuseAll()
        }
        .onReceive(NotificationCenter.default.publisher(for: .cleanWorkspace)) { _ in
            jars.removeAll()
        }
        .onReceive(NotificationCenter.default.publisher(for: .soundlessPreview)) { _ in
            toggleGlow()
        }
        .onReceive(NotificationCenter.default.publisher(for: .colorRebalance)) { _ in
            harmonize()
        }
    }

    // MARK: UI Blocks

    var creationBlock: some View {
        VStack(alignment: .leading, spacing: 14) {

            // Name input
            TextField("New jar name...", text: $newJarName)
                .textFieldStyle(.roundedBorder)

            // Density slider
            HStack {
                Text("Density")
                    .foregroundColor(.white.opacity(0.8))
                Slider(value: $newDensity, in: 0...1)
            }

            // Tone slider
            HStack {
                Text("Tone")
                    .foregroundColor(.white.opacity(0.8))
                Slider(value: $newTone, in: 0...1)
            }

            Button(action: addJar) {
                Text("Add Jar")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.black)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(Color.white)
                    .cornerRadius(12)
            }
        }
    }

    // Jar Card Rendering
    func jarRow(_ jar: Jar) -> some View {
        VStack(alignment: .leading, spacing: 10) {

            HStack {
                Text(jar.name)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(.white)

                Spacer()

                Button(role: .destructive) {
                    delete(jar)
                } label: {
                    Image(systemName: "trash")
                        .foregroundColor(.white.opacity(0.7))
                }
            }

            // Glass-jar visual block
            ZStack {
                RoundedRectangle(cornerRadius: 18)
                    .fill(
                        LinearGradient(
                            colors: [
                                toneColor(jar.tone).opacity(0.35),
                                toneColor(jar.tone + 0.15).opacity(0.5)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(
                                Color.white.opacity(jar.glow ? 0.85 : 0.12),
                                lineWidth: jar.glow ? 3 : 1
                            )
                    )
                    .animation(.easeInOut(duration: 0.6), value: jar.glow)

                VStack(spacing: 4) {
                    Text("Density \(Int(jar.density*100))%")
                        .foregroundColor(.white.opacity(0.8))
                        .font(.system(size: 13))
                    Text("Tone \(Int(jar.tone*100))%")
                        .foregroundColor(.white.opacity(0.7))
                        .font(.system(size: 13))
                    Text("Texture \(Int(jar.textureScore*100))%")
                        .foregroundColor(.white.opacity(0.65))
                        .font(.system(size: 13))
                }
            }
            .frame(height: 120)

        }
        .padding(16)
        .background(Color.white.opacity(0.05))
        .cornerRadius(18)
    }

    // MARK: Logic

    func addJar() {
        let name = newJarName.isEmpty ? autoName() : newJarName
        let jar = Jar(
            name: name,
            density: newDensity,
            tone: newTone,
            textureScore: (newDensity + newTone) / 2
        )

        jars.append(jar)

        newJarName = ""
        newDensity = 0.5
        newTone = 0.5
    }

    func delete(_ jar: Jar) {
        jars.removeAll { $0.id == jar.id }
    }

    // Name generator
    func autoName() -> String {
        let a = ["Echo", "Silent", "Glass", "Velvet", "Night", "Drift", "Bloom"]
        let b = ["Berry", "Plum", "Mist", "Syrup", "Tide", "Seed", "Hollow"]
        return "\(a.randomElement()!) \(b.randomElement()!)"
    }

    // Color for tone
    func toneColor(_ t: Double) -> Color {
        Color(
            hue: t.truncatingRemainder(dividingBy: 1),
            saturation: 0.6,
            brightness: 0.9
        )
    }

    // Global Actions

    func infuseAll() {
        for i in jars.indices {
            jars[i].density = Double.random(in: 0.2...1)
            jars[i].tone = Double.random(in: 0...1)
            jars[i].textureScore = Double.random(in: 0.25...1)
        }
    }

    func toggleGlow() {
        for i in jars.indices {
            jars[i].glow.toggle()
        }
    }

    func harmonize() {
        let avgTone = jars.map { $0.tone }.reduce(0, +) / Double(max(jars.count, 1))
        let avgDs   = jars.map { $0.density }.reduce(0, +) / Double(max(jars.count, 1))

        for i in jars.indices {
            jars[i].tone = (jars[i].tone + avgTone) / 2
            jars[i].density = (jars[i].density + avgDs) / 2
            jars[i].textureScore = (jars[i].density + jars[i].tone) / 2
        }
    }
}


#Preview {
    JarGalleryView()
}
