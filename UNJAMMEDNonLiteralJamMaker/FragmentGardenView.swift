import SwiftUI
import Combine
import UIKit

// MARK: - Notification Names used by global menu
extension Notification.Name {
    static let jamInfuse = Notification.Name("unjammed.jamInfuse")
    static let cleanWorkspace = Notification.Name("unjammed.cleanWorkspace")
    static let soundlessPreview = Notification.Name("unjammed.soundlessPreview")
    static let colorRebalance = Notification.Name("unjammed.colorRebalance")
}

// MARK: - Fragment Model
struct FragmentModel: Identifiable, Hashable {
    let id: UUID
    let name: String
    let baseColor: Color
    let motionSeed: Double // used for per-fragment animation offsets
    let description: String
    
    init(name: String, colorHex: String, description: String = "") {
        self.id = UUID()
        self.name = name
        self.baseColor = Color(hex: colorHex)
        self.motionSeed = Double(Int.random(in: 0...1000)) / 1000.0
        self.description = description
    }
}

// MARK: - Fragment Garden View (Full Logic)
struct FragmentGardenView: View {
    // Core data
    @State private var fragments: [FragmentModel] = [
        .init(name: "Whisper", colorHex: "A8F3E6", description: "Thin, airy texture with light drift."),
        .init(name: "Spark", colorHex: "FFD24D", description: "Bright pop that adds micro-crisps."),
        .init(name: "Loop", colorHex: "7FD3FF", description: "Cyclic note that causes swirling motion."),
        .init(name: "Drift", colorHex: "CDA8FF", description: "Slow-moving, smooth body."),
        .init(name: "Echo", colorHex: "FF9EC9", description: "Faint repeat ripples that linger."),
        .init(name: "Bloom", colorHex: "FF6F61", description: "Expansive, warm blossom feel."),
        .init(name: "Static", colorHex: "B7B7FF", description: "Fine grain, slight shimmer."),
        .init(name: "Ghostlight", colorHex: "9EF5B2", description: "Faint glow, subtle depth.")
    ]
    
    // Selection & mixing
    @State private var selectedFragments: [FragmentModel] = []
    @State private var draggingFragment: FragmentModel?
    @State private var arrangement: [FragmentModel] = [] // fragments in the mixing area
    @State private var showDetailFor: FragmentModel?
    
    // UI state
    @State private var showPreviewPulse: Bool = false
    @State private var suggestedPalette: [Color] = []
    @State private var cancellables: [AnyCancellable] = []
    
    // For small animation timers
    @State private var clock: Double = 0.0
    private let timer = Timer.publish(every: 0.016, on: .main, in: .common).autoconnect()
    
    // MARK: - Body
    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Background subtle canvas
                LinearGradient(
                    colors: [Color(hex: "0A0A0A"), Color(hex: "0F1720").opacity(0.7)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                ScrollView(.horizontal) {
                    HStack(spacing: 22) {
                        ScrollView(.vertical, showsIndicators: true) {
                        VStack(alignment: .leading, spacing: 12) {
                            header
                            
                            Text("Tap to add. Long press for detail. Drag into the mixer to place.")
                                .font(.system(size: 13))
                                .foregroundColor(Color.white.opacity(0.7))
                            
                            
                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 86), spacing: 14)], spacing: 14) {
                                    
                                    ForEach(fragments) { f in
                                        FragmentTile(fragment: f,
                                                     isSelected: selectedFragments.contains(f),
                                                     timeOffset: clock)
                                        .onTapGesture {
                                            toggleSelect(f)
                                        }
                                        .onLongPressGesture(minimumDuration: 0.45) {
                                            showDetailFor = f
                                        }
                                        .gesture(DragGesture(minimumDistance: 6)
                                            .onChanged { value in
                                                withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                                                    draggingFragment = f
                                                }
                                            }
                                            .onEnded { value in
                                                let dropPoint = value.location
                                                let mixerFrame = mixerFrameIn(geo: geo)
                                                if mixerFrame.contains(dropPoint) {
                                                    placeIntoMixer(f)
                                                }
                                                draggingFragment = nil
                                            }
                                        )
                                    }
                                }
                                
                                .padding(.top, 6)
                                
                            }
                            
                        }
                        .frame(width: min(geo.size.width * 0.44, 420))
                        .padding(24)
                        
                        // Right: Mixer Canvas + Preview
                        VStack(spacing: 14) {
                            HStack {
                                Text("Mixer")
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundColor(.white)
                                Spacer()
                                Button(action: { randomizeInfuse() }) {
                                    Label("Infuse", systemImage: "wand.and.stars")
                                        .labelStyle(.iconOnly)
                                        .padding(8)
                                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.03)))
                                }
                            }
                            
                            ZStack {
                                // Mixer base
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color.white.opacity(0.03))
                                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.04), lineWidth: 1))
                                    .frame(maxWidth: .infinity, maxHeight: 360)
                                    .overlay(
                                        // Animated blended preview layer
                                        MixerPreviewView(fragments: arrangement, pulse: showPreviewPulse, time: clock)
                                            .clipShape(RoundedRectangle(cornerRadius: 16))
                                    )
                                    .contentShape(RoundedRectangle(cornerRadius: 16))
                                    .gesture(
                                        TapGesture(count: 2).onEnded { // double tap to clear arrangement
                                            clearMixer()
                                        }
                                    )
                                
                                // Draggable items inside mixer
                                ForEach(arrangement) { f in
                                    MixerTokenView(fragment: f, time: clock)
                                        .position(positionFor(fragment: f, in: geo))
                                        .gesture(DragGesture()
                                            .onChanged { v in
                                                moveFragment(f, to: v.location)
                                            }
                                            .onEnded { _ in /* keep placed */ }
                                        )
                                }
                            }
                            
                            // Controls & metadata
                            HStack(spacing: 12) {
                                VStack(alignment: .leading) {
                                    Text("Current Mix")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.white)
                                    Text(arrangement.isEmpty ? "Empty — add fragments" : arrangement.map{ $0.name }.joined(separator: ", "))
                                        .font(.system(size: 12))
                                        .foregroundColor(Color.white.opacity(0.65))
                                        .lineLimit(1)
                                }
                                Spacer()
                                Button(action: togglePreviewPulse) {
                                    Image(systemName: "playpause.fill")
                                        .padding(10)
                                        .background(Circle().fill(Color.white.opacity(0.02)))
                                }
                                Button(action: suggestPalette) {
                                    Image(systemName: "paintpalette")
                                        .padding(10)
                                        .background(Circle().fill(Color.white.opacity(0.02)))
                                }
                                Button(action: shareSnapshot) {
                                    Image(systemName: "square.and.arrow.up")
                                        .padding(10)
                                        .background(Circle().fill(Color.white.opacity(0.02)))
                                }
                            }
                            .padding(.horizontal, 6)
                            
                            Spacer()
                        }
                        .padding(20)
                        .frame(maxWidth: .infinity)
                    }
                    .padding(.vertical, 12)
                }
                // Floating detail sheet
                if let detail = showDetailFor {
                    FragmentDetailSheet(fragment: detail) {
                        showDetailFor = nil
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(2)
                }
                
                // Suggested palette popover
                if !suggestedPalette.isEmpty {
                    PaletteSuggestionView(colors: suggestedPalette) {
                        suggestedPalette = []
                    }
                    .transition(.opacity.combined(with: .scale))
                    .zIndex(3)
                }
            }
            .onAppear { setupNotifications() }
            .onDisappear { removeNotifications() }
            .onReceive(timer) { _ in clock += 0.016 }
            .animation(.easeInOut, value: arrangement)
        }
    }
    
    // MARK: - UI pieces
    
    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Fragment Garden")
                .font(.system(size: 30, weight: .bold))
                .foregroundColor(.white)
            Text("Build your base by collecting and placing fragments into the mixer.")
                .font(.system(size: 13))
                .foregroundColor(Color.white.opacity(0.7))
        }
    }
    
    // MARK: - Selection & Arrangement Logic
    
    private func toggleSelect(_ f: FragmentModel) {
        if selectedFragments.contains(f) {
            selectedFragments.removeAll { $0 == f }
        } else {
            selectedFragments.append(f)
            // also add to arrangement by default (center-ish)
            placeIntoMixer(f)
        }
    }
    
    private func placeIntoMixer(_ f: FragmentModel) {
        // avoid duplicates in arrangement; if exists, nudge it
        if arrangement.contains(f) { return }
        var placed = f
        arrangement.append(placed)
        // animate small insertion (handled by animation on arrangement binding)
        Haptics.soft()
    }
    
    private func clearMixer() {
        withAnimation(.spring()) {
            arrangement.removeAll()
        }
        Haptics.light()
    }
    
    private func moveFragment(_ fragment: FragmentModel, to location: CGPoint) {
        // store offset by reordering arrangement: we keep order stable but here we don't track explicit positions
        // For a simple UX, moving a fragment will keep it in arrangement; we could store positions in a dictionary if needed
        // (we keep it simple but provide positionFor which maps relative index to position)
        // This placeholder keeps the fragment in the arrangement only; the visual moves with gesture.
    }
    
    private func positionFor(fragment: FragmentModel, in geo: GeometryProxy) -> CGPoint {
        // Spread tokens across the mixer area in a deterministic but dynamic layout.
        guard let idx = arrangement.firstIndex(of: fragment) else {
            return CGPoint(x: geo.size.width * 0.7, y: geo.size.height * 0.37)
        }
        // base area for mixer tokens (right column area)
        let startX = min(geo.size.width * 0.6, 120)
        let width = min(geo.size.width * 0.32, 180)
        let tokenX = CGFloat(startX) + CGFloat( (idx % 3) ) * (width / 3) + 40
        let tokenY = CGFloat(220 + (idx / 3) * 60)
        // small wobbles for organic motion
        let wobbleX = sin(clock + fragment.motionSeed * 6.28) * 6
        let wobbleY = cos(clock * 0.7 + fragment.motionSeed * 3.14) * 6
        return CGPoint(x: tokenX + wobbleX, y: tokenY + wobbleY)
    }
    
    // compute visible mixer frame (rough) relative to full view coordinates used for drag drop detection
    private func mixerFrameIn(geo: GeometryProxy) -> CGRect {
        // approximate: right-side vertical area reserved for mixer
        let x = geo.size.width * 0.48
        let y: CGFloat = 88
        let w = geo.size.width - x - 40
        let h = CGFloat(360)
        return CGRect(x: x, y: y, width: w, height: h)
    }
    
    // MARK: - Global Menu Actions (wired to NotificationCenter)
    private func setupNotifications() {
        cancellables.append(NotificationCenter.default.publisher(for: .jamInfuse).sink { _ in
            randomizeInfuse()
        })
        cancellables.append(NotificationCenter.default.publisher(for: .cleanWorkspace).sink { _ in
            clearMixer()
            selectedFragments.removeAll()
        })
        cancellables.append(NotificationCenter.default.publisher(for: .soundlessPreview).sink { _ in
            togglePreviewPulse()
        })
        cancellables.append(NotificationCenter.default.publisher(for: .colorRebalance).sink { _ in
            suggestPalette()
        })
    }
    private func removeNotifications() {
        cancellables.forEach { $0.cancel() }
        cancellables.removeAll()
    }
    
    // Jam Infuser: produce a random but meaningful mix
    private func randomizeInfuse() {
        withAnimation(.spring()) {
            arrangement.removeAll()
            // pick 2-4 fragments, bias toward variety
            let count = Int.random(in: 2...4)
            let chosen = fragments.shuffled().prefix(count)
            arrangement.append(contentsOf: chosen)
            // update selectedFragments to reflect arrangement
            selectedFragments = Array(arrangement)
            // quick pulse preview
            showPreviewPulse = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                withAnimation { showPreviewPulse = false }
            }
        }
        Haptics.soft()
    }
    
    // Toggle preview pulse animation
    private func togglePreviewPulse() {
        withAnimation(.easeInOut(duration: 0.6)) {
            showPreviewPulse.toggle()
        }
    }
    
    // Color Rebalancer: suggest a small palette based on current arrangement
    private func suggestPalette() {
        // If empty, suggest a neutral + a bright pair
        let baseColors = arrangement.map { $0.baseColor }
        var palette: [Color] = []
        if baseColors.isEmpty {
            palette = [Color(hex: "2B2B2B"), Color(hex: "FF6F61"), Color(hex: "7FD3FF")]
        } else {
            // pick up to 3 harmonious picks: average hues
            palette.append(contentsOf: Array(baseColors.prefix(3)))
            // ensure at least 3
            while palette.count < 3 {
                palette.append(Color.white.opacity(0.08))
            }
        }
        withAnimation(.spring()) {
            suggestedPalette = palette
        }
        // auto-dismiss
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
            withAnimation { suggestedPalette = [] }
        }
    }
    
    // Snapshot & share (simple UIView snapshot)
    private func shareSnapshot() {
        // Render current mixer into an image snapshot using a hosting controller
        let controller = UIHostingController(rootView: MixerSnapshotView(fragments: arrangement))
        controller.view.bounds = CGRect(x: 0, y: 0, width: 1200, height: 1200)
        controller.view.backgroundColor = UIColor.clear
        let renderer = UIGraphicsImageRenderer(size: controller.view.bounds.size)
        let img = renderer.image { ctx in
            controller.view.drawHierarchy(in: controller.view.bounds, afterScreenUpdates: true)
        }
        let av = UIActivityViewController(activityItems: [img], applicationActivities: nil)
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let root = windowScene.windows.first?.rootViewController {
            root.present(av, animated: true)
        }
    }
}

#Preview {
    FragmentGardenView()
}
// MARK: - Subviews

// Fragment Tile in library
private struct FragmentTile: View {
    let fragment: FragmentModel
    let isSelected: Bool
    let timeOffset: Double
    
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14)
                .fill(LinearGradient(colors: [fragment.baseColor.opacity(0.16), Color.black.opacity(0.08)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(height: 86)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(isSelected ? fragment.baseColor.opacity(0.9) : Color.white.opacity(0.03), lineWidth: isSelected ? 2.5 : 1))
                .shadow(color: fragment.baseColor.opacity(isSelected ? 0.25 : 0.06), radius: isSelected ? 10 : 4, x: 0, y: 6)
            
            HStack(spacing: 12) {
                Circle()
                    .fill(fragment.baseColor)
                    .frame(width: 44, height: 44)
                    .overlay(Circle().stroke(Color.white.opacity(0.06), lineWidth: 1))
                    .scaleEffect(1 + sin(timeOffset + fragment.motionSeed * 6.28) * 0.035)
                    .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true), value: timeOffset)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(fragment.name)
                        .foregroundColor(.white)
                        .font(.system(size: 14, weight: .semibold))
                    Text(fragment.description)
                        .foregroundColor(Color.white.opacity(0.6))
                        .font(.system(size: 11))
                        .lineLimit(2)
                }
                Spacer()
            }
            .padding(.horizontal, 12)
        }
    }
}

// Token used in the mixer (visual)
private struct MixerTokenView: View {
    let fragment: FragmentModel
    let time: Double
    
    var body: some View {
        ZStack {
            Circle()
                .fill(fragment.baseColor)
                .frame(width: 44, height: 44)
                .shadow(color: fragment.baseColor.opacity(0.26), radius: 10, x: 0, y: 6)
            Text(fragment.name.prefix(1))
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.black.opacity(0.85))
        }
        .scaleEffect(1 + 0.03 * CGFloat(sin(time + fragment.motionSeed * 6.28)))
        .rotationEffect(.degrees(Double(sin(time + fragment.motionSeed) * 3)))
    }
}

// Animated Mixer preview (non-audio-driven visualization)


// Detail sheet for fragment long-press
private struct FragmentDetailSheet: View {
    let fragment: FragmentModel
    let onClose: () -> Void
    @State private var scale: CGFloat = 0.8
    
    var body: some View {
        VStack(spacing: 14) {
            Capsule().frame(width: 36, height: 4).foregroundColor(Color.white.opacity(0.12))
                .padding(.top, 8)
            HStack {
                Circle().fill(fragment.baseColor).frame(width: 56, height: 56)
                VStack(alignment: .leading, spacing: 2) {
                    Text(fragment.name).font(.system(size: 18, weight: .bold))
                    Text(fragment.description).font(.system(size: 12)).foregroundColor(Color.white.opacity(0.7))
                }
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark.circle.fill").font(.system(size: 20)).foregroundColor(Color.white.opacity(0.7))
                }
            }
            .padding(.horizontal, 18)
            
            HStack(spacing: 12) {
                Button(action: {
                    // Quick add-to-mixer action: send notification to parent? For simplicity, close and rely on internal parent handlers
                    NotificationCenter.default.post(name: .jamInfuse, object: nil)
                    onClose()
                }) {
                    Text("Infuse Variation").font(.system(size: 14, weight: .semibold)).padding().frame(maxWidth: .infinity)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.04)))
                }
                Button(action: {
                    // Example: copy fragment name to clipboard
                    UIPasteboard.general.string = fragment.name
                }) {
                    Image(systemName: "doc.on.doc").padding(12).background(Circle().fill(Color.white.opacity(0.03)))
                }
            }
            .padding(.horizontal, 18)
            
            Spacer(minLength: 8)
        }
        .frame(maxWidth: 720)
        .padding(.vertical, 12)
        .background(BlurView(style: .systemUltraThinMaterialDark))
        .cornerRadius(16)
        .padding(.horizontal, 22)
        .padding(.bottom, 36)
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { scale = 1.0 }
        }
        .scaleEffect(scale)
    }
}

// Snapshot view used to generate share image
private struct MixerSnapshotView: View {
    let fragments: [FragmentModel]
    
    var body: some View {
        ZStack {
            Color.black
            MixerPreviewView(fragments: fragments, pulse: true, time: 0)
                .frame(width: 1200, height: 1200)
        }
    }
}

// Palette suggestion popup
private struct PaletteSuggestionView: View {
    let colors: [Color]
    let onClose: () -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Suggested Palette").font(.system(size: 14, weight: .semibold)).foregroundColor(.white)
                Spacer()
                Button(action: onClose) { Image(systemName: "xmark").foregroundColor(.white.opacity(0.7)) }
            }
            HStack(spacing: 10) {
                ForEach(colors.indices, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 8)
                        .fill(colors[i])
                        .frame(width: 72, height: 72)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.04), lineWidth: 1))
                }
            }
        }
        .padding(16)
        .frame(maxWidth: 420)
        .background(BlurView(style: .systemUltraThinMaterialDark))
        .cornerRadius(14)
        .padding(.top, 90)
    }
}
