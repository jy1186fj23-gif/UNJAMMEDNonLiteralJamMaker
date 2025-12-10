import SwiftUI

struct TexturePotsView: View {
    @State private var viscosity: Double = 0.4
    @State private var granularity: Double = 0.2
    @State private var warmth: Double = 0.6

    @State private var isPreviewing = false

    let defaultValues = (v: 0.4, g: 0.2, w: 0.6)

    var body: some View {
        VStack(alignment: .leading, spacing: 26) {

            HStack {
                Text("Texture Pots")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundColor(.white)

                if isPreviewing {
                    Circle()
                        .fill(Color.white.opacity(0.3))
                        .frame(width: 14, height: 14)
                        .transition(.scale)
                        .animation(.easeInOut(duration: 0.8).repeatForever(), value: isPreviewing)
                }
            }

            textureBar(title: "Viscosity", value: viscosity, color: .blue)
            textureBar(title: "Granularity", value: granularity, color: .purple)
            textureBar(title: "Warmth", value: warmth, color: .orange)

            Spacer()

            previewBlock
        }
        .padding(24)
        .onReceive(NotificationCenter.default.publisher(for: .jamInfuse)) { _ in
            infuse()
        }
        .onReceive(NotificationCenter.default.publisher(for: .cleanWorkspace)) { _ in
            reset()
        }
        .onReceive(NotificationCenter.default.publisher(for: .soundlessPreview)) { _ in
            togglePreview()
        }
        .onReceive(NotificationCenter.default.publisher(for: .colorRebalance)) { _ in
            harmonize()
        }
    }

    // MARK: UI Blocks

    func textureBar(title: String, value: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .foregroundColor(.white.opacity(0.8))

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color.white.opacity(0.08))

                    RoundedRectangle(cornerRadius: 20)
                        .fill(color.opacity(0.6))
                        .frame(width: geo.size.width * value)
                        .animation(.easeOut(duration: 0.35), value: value)
                }
            }
            .frame(height: 16)
        }
    }

    var previewBlock: some View {
        RoundedRectangle(cornerRadius: 22)
            .fill(
                LinearGradient(
                    colors: [
                        Color(red: warmth, green: viscosity, blue: granularity),
                        Color(red: viscosity, green: granularity, blue: warmth)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .opacity(isPreviewing ? 1 : 0.75)
            .frame(height: 160)
            .overlay(
                Text(isPreviewing ? "Preview Mode" : "Generated Texture")
                    .foregroundColor(.white.opacity(0.85))
                    .font(.system(size: 16, weight: .medium))
            )
            .animation(.easeInOut(duration: 0.8), value: isPreviewing)
    }

    // MARK: Logic

    func infuse() {
        viscosity = Double.random(in: 0.15...1)
        granularity = Double.random(in: 0...0.85)
        warmth = Double.random(in: 0.1...1)
    }

    func reset() {
        viscosity = defaultValues.v
        granularity = defaultValues.g
        warmth = defaultValues.w
        isPreviewing = false
    }

    func togglePreview() {
        isPreviewing.toggle()
    }

    func harmonize() {
        let avg = (viscosity + granularity + warmth) / 3
        viscosity = avg * 0.95
        granularity = avg * 1.05
        warmth = avg * 1.1
    }
}


#Preview {
    TexturePotsView()
}
