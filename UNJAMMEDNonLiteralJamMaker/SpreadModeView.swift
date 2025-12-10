import SwiftUI

struct SpreadModeView: View {
    @State private var strokes: [SpreadStroke] = []
    @State private var currentStroke: SpreadStroke? = nil

    @State private var particles: [SpreadParticle] = []
    @State private var exportSheet = false
    @State private var exportedProfile: SpreadProfile? = nil

    @GestureState private var fingerLocation: CGPoint = .zero
    @GestureState private var isTouching: Bool = false
    @State private var showTip = true

    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                // *** PLACEHOLDER TIP BEFORE USER DRAWS ***
               

                // *** BACKGROUND FIELD ***
                Color.black
                    .ignoresSafeArea()

                if showTip {
                    VStack(spacing: 16) {
                        Image(systemName: "hand.draw")
                            .font(.system(size: 50))
                            .foregroundColor(.white.opacity(0.4))

                        Text("Drag your finger to begin spreading.")
                            .font(.title3.weight(.semibold))
                            
                            .foregroundColor(.white.opacity(0.6))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    }
                    .padding()
                    .transition(.opacity.combined(with: .scale))
                }
                // *** STROKES LAYER ***
                ForEach(strokes) { stroke in
                    SpreadStrokeView(stroke: stroke)
                }

                if let stroke = currentStroke {
                    SpreadStrokeView(stroke: stroke)
                }

                // *** PARTICLES LAYER ***
                ForEach(particles) { p in
                    Circle()
                        .fill(p.color.opacity(p.life))
                        .frame(width: p.size, height: p.size)
                        .position(p.position)
                }

                // *** EXPORT BUTTON ***
                VStack {
                    Spacer()
                    Button(action: exportProfile) {
                        Text("Export Spread Profile")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.white.opacity(0.1))
                            .cornerRadius(14)
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 30)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating($fingerLocation) { value, state, _ in
                        state = value.location

                        if showTip {
                            withAnimation(.easeOut(duration: 0.25)) {
                                showTip = false
                            }
                        }

                        updateCurrentStroke(with: value.location, in: geo.size)
                        spawnParticles(at: value.location)
                    }

                    .onEnded { _ in
                        endStroke()
                    }
            )
            .onReceive(NotificationCenter.default.publisher(for: .cleanWorkspace)) { _ in
                withAnimation(.easeInOut(duration: 0.2)) {
                    strokes.removeAll()
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .colorRebalance)) { _ in
                autoRebalanceColors()
            }
            .sheet(isPresented: $exportSheet) {
                if let profile = exportedProfile {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Spread Profile")
                            .font(.title).bold()

                        Text("Total strokes: \(profile.totalStrokes)")
                        Text("Dominant hue: \(profile.dominantHue)")
                        Text("Energy score: \(Int(profile.energyScore))")

                        Spacer()
                    }
                    .padding()
                }
            }
        }
    }

    // MARK: - Stroke Logic

    private func updateCurrentStroke(with point: CGPoint, in size: CGSize) {
        if currentStroke == nil {
            currentStroke = SpreadStroke(points: [], hue: Double.random(in: 0...1))
        }

        guard var stroke = currentStroke else { return }

        if let last = stroke.points.last {
            let dist = hypot(point.x - last.x, point.y - last.y)
            if dist < 3 { return }
        }

        let velocity = stroke.points.last.map { last -> CGFloat in
            hypot(point.x - last.x, point.y - last.y)
        } ?? 0

        let width = max(4, min(40, velocity * 0.3))

        stroke.points.append(point)
        stroke.widths.append(width)

        currentStroke = stroke
    }

    private func endStroke() {
        guard let stroke = currentStroke else { return }
        strokes.append(stroke)
        currentStroke = nil
    }

    // MARK: - Particles

    private func spawnParticles(at location: CGPoint) {
        let count = Int.random(in: 2...6)

        for _ in 0..<count {
            let particle = SpreadParticle(
                position: location,
                size: CGFloat.random(in: 3...10),
                color: Color(hue: Double.random(in: 0...1), saturation: 0.8, brightness: 1),
                life: 1,
                velocity: CGSize(
                    width: CGFloat.random(in: -2...2),
                    height: CGFloat.random(in: -2...2)
                )
            )

            particles.append(particle)
        }

        animateParticles()
    }

    private func animateParticles() {
        withAnimation(.linear(duration: 1)) {
            particles = particles.map {
                var p = $0
                p.position.x += p.velocity.width * 20
                p.position.y += p.velocity.height * 20
                p.life = 0
                return p
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            particles.removeAll()
        }
    }

    // MARK: - Color Rebalancer

    private func autoRebalanceColors() {
        guard !strokes.isEmpty else { return }

        let newHue = Double.random(in: 0...1)

        withAnimation(.easeInOut(duration: 0.4)) {
            strokes = strokes.map { stroke in
                var s = stroke
                s.hue = newHue
                return s
            }
        }
    }

    // MARK: - Export

    private func exportProfile() {
        exportedProfile = SpreadProfile(
            totalStrokes: strokes.count,
            dominantHue: detectDominantHue(),
            energyScore: calculateEnergy()
        )

        exportSheet = true
    }

    private func detectDominantHue() -> Double {
        guard !strokes.isEmpty else { return 0 }
        return strokes.map { $0.hue }.reduce(0, +) / Double(strokes.count)
    }

    private func calculateEnergy() -> Double {
        strokes.reduce(0) { $0 + Double($1.points.count) }
    }
}

// MARK: - Models

struct SpreadStroke: Identifiable {
    let id = UUID()
    var points: [CGPoint]
    var widths: [CGFloat] = []
    var hue: Double
}

struct SpreadParticle: Identifiable {
    let id = UUID()
    var position: CGPoint
    var size: CGFloat
    var color: Color
    var life: CGFloat
    var velocity: CGSize
}

struct SpreadProfile {
    let totalStrokes: Int
    let dominantHue: Double
    let energyScore: Double
}

// MARK: - Stroke Renderer

struct SpreadStrokeView: View {
    let stroke: SpreadStroke

    var body: some View {
        Canvas { ctx, size in
            guard stroke.points.count > 1 else { return }

            var path = Path()

            for idx in 1..<stroke.points.count {
                let p0 = stroke.points[idx - 1]
                let p1 = stroke.points[idx]
                if idx == 1 {
                    path.move(to: p0)
                }
                path.addLine(to: p1)
            }

            let color = Color(hue: stroke.hue, saturation: 0.85, brightness: 1)
            let avgWidth = stroke.widths.reduce(0, +) / CGFloat(max(stroke.widths.count, 1))

            ctx.stroke(
                path,
                with: .color(color),
                style: StrokeStyle(
                    lineWidth: avgWidth,
                    lineCap: .round,
                    lineJoin: .round
                )
            )
        }
    }
}



#Preview {
    SpreadModeView()
}
