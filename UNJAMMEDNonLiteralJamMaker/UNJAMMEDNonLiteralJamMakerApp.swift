import SwiftUI

enum UJTheme {
    // Base black canvas
    static let canvas = Color(hex: "0A0A0A")

    // Bright accents
    static let chromaticRed = Color(hex: "FF335E")
    static let luminousGold = Color(hex: "FFD84A")
    static let etherCyan = Color(hex: "45F2FF")
    static let glowViolet = Color(hex: "A858FF")
    static let velvetOrange = Color(hex: "FF7F36")

    // Neutrals
    static let mistGray = Color(hex: "C8C8C8")
    static let ashBlue = Color(hex: "3A3F4A")
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// Simple haptic feedback helper


// -----------------------------
// MARK: - Tab Model
// -----------------------------

enum UJTab: Int, CaseIterable, Identifiable {
    case garden, textures, seeds, gallery, spread, extras // extras demonstrates 6th tab support
    var id: Int { rawValue }

    var title: String {
        switch self {
        case .garden: return "Garden"
        case .textures: return "Textures"
        case .seeds: return "Seeds"
        case .gallery: return "Gallery"
        case .spread: return "Spread"
        case .extras: return "Extras"
        }
    }

    var systemImage: String {
        switch self {
        case .garden: return "leaf"
        case .textures: return "paintpalette"
        case .seeds: return "quote.bubble"
        case .gallery: return "tray"
        case .spread: return "pencil.tip"
        case .extras: return "sparkles"
        }
    }
}

// -----------------------------
// MARK: - Main App Entry (Previewable)
// -----------------------------

import SwiftUI

@main
struct UnJammedApp: App {
    @AppStorage("unjammed.didCompleteOnboarding") private var didCompleteOnboarding = false

    var body: some Scene {
        WindowGroup {
            LaunchAndOnboardView()
                .environment(
                    \.colorScheme,
                    UITraitCollection.current.userInterfaceStyle == .dark ? .dark : .light
                )
        }
    }
}

// MARK: - Launch + Onboarding Coordinator

struct LaunchAndOnboardView: View {
    @AppStorage("unjammed.didCompleteOnboarding") private var didCompleteOnboarding = false
    @State private var showLoader = true
    @State private var showRoot = false

    var body: some View {
        ZStack {
            if showRoot {
                RootTabView()
            } else if !didCompleteOnboarding {
                OnboardingView(didComplete: $didCompleteOnboarding, showRoot: $showRoot)
            } else {
                Color.black.ignoresSafeArea() // fallback background during loader
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                // hide loader after 3 seconds
                withAnimation(.easeOut(duration: 0.6)) {
                    showLoader = false
                }
                // show RootTabView if onboarding done
                if didCompleteOnboarding {
                    showRoot = true
                }
            }
        }
        .overlay(
            Group {
                if showLoader {
                    LoaderView()
                        .transition(.opacity)
                }
            }
        )
    }
}

// MARK: - Loader View (3s)

struct LoaderView: View {
    @State private var animate = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 20) {
                Image(systemName: "drop.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 80, height: 80)
                    .foregroundColor(.orange)
                    .rotationEffect(.degrees(animate ? 360 : 0))
                    .animation(.linear(duration: 2).repeatForever(autoreverses: false), value: animate)
                Text("UnJammed")
                    .font(.largeTitle.bold())
                    .foregroundColor(.white)
            }
        }
        .onAppear { animate = true }
    }
}

// MARK: - Onboarding View

struct OnboardingView: View {
    @Binding var didComplete: Bool
    @State private var currentIndex = 0
    @Binding var showRoot: Bool
    private let slides = [
        ("hand.draw", "Spread your creativity", "Drag your finger to start spreading jam and textures."),
        ("leaf.fill", "Grow your garden", "Add seeds, textures, and colors to your jam garden."),
        ("photo.on.rectangle", "Gallery & inspiration", "View and organize your jars and spreads."),
        ("sparkles", "Make it yours", "Infuse your unique style and share your jam world.")
    ]

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 40) {
                Spacer()
                Image(systemName: slides[currentIndex].0)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 120, height: 120)
                    .foregroundColor(.orange)
                VStack(spacing: 12) {
                    Text(slides[currentIndex].1)
                        .font(.title.bold())
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                    Text(slides[currentIndex].2)
                        .font(.body)
                        .foregroundColor(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }
                Spacer()
                HStack {
                    ForEach(0..<slides.count, id: \.self) { i in
                        Circle()
                            .fill(i == currentIndex ? Color.orange : Color.white.opacity(0.3))
                            .frame(width: 10, height: 10)
                    }
                }
                Button(action: nextSlide) {
                    Text(currentIndex == slides.count - 1 ? "Get Started" : "Next")
                        .bold()
                        .foregroundColor(.black)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.orange)
                        .cornerRadius(12)
                        .padding(.horizontal, 40)
                }
                Spacer().frame(height: 40)
            }
        }
    }

    private func nextSlide() {
        if currentIndex < slides.count - 1 {
            withAnimation { currentIndex += 1 }
        } else {
            withAnimation { didComplete = true; showRoot = true }
        }
    }
}


// -----------------------------
// MARK: - RootTabView (Container)
// -----------------------------

struct RootTabView: View {
    @State private var selection: UJTab = .garden
    @State private var showGlobalMenu: Bool = false

    var body: some View {
        ZStack(alignment: .top) {
            // Canvas background
            UJTheme.canvas
                .ignoresSafeArea()

            // Active content
            VStack(spacing: 0) {
                // Top safe area + spacer for floating button
                Spacer().frame(height: 56)

                // Content
                Group {
                    switch selection {
                    case .garden: FragmentGardenView()
                    case .textures: TexturePotsView()
                    case .seeds: StorySeedsView()
                    case .gallery: JarGalleryView()
                    case .spread: SpreadModeView()
                    case .extras: ExtrasView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Custom Tab Bar
                CustomTabBar(selection: $selection)
                    .padding(.bottom, safeAreaBottomInset())
            }

            // Top-right global button
            VStack {
                HStack {
                    Spacer()
                    TopGlobalButton(action: { withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) { showGlobalMenu.toggle(); Haptics.soft() } }, isActive: showGlobalMenu)
                        .padding(.top, 10)
                        .padding(.trailing, 16)
                }
                Spacer()
            }

            // Global modal
            if showGlobalMenu {
                GlobalMenuView(isPresented: $showGlobalMenu)
                    .transition(.asymmetric(insertion: .scale.combined(with: .opacity), removal: .opacity))
                    .zIndex(2)
            }
        }
        .animation(.default, value: selection)
    }
}

// Helper to get safe area bottom inset
private func safeAreaBottomInset() -> CGFloat {
    UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .first?
        .windows
        .first?
        .safeAreaInsets.bottom ?? 0
}

// -----------------------------
// MARK: - Custom Tab Bar
// -----------------------------

struct CustomTabBar: View {
    @Binding var selection: UJTab
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: 18) {
            ForEach(UJTab.allCases) { tab in
                TabButton(tab: tab, isSelected: tab == selection) {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.7)) {
                        selection = tab
                        Haptics.light()
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.ultraThinMaterial)
                
        )
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }
}

struct TabButton: View {
    let tab: UJTab
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                ZStack {
                    if isSelected {
                        Circle()
                            .fill(LinearGradient(colors: [UJTheme.etherCyan, UJTheme.glowViolet], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 44, height: 44)
                            .matchedGeometryEffect(id: "tabBackground", in: Namespace().wrappedValue)
                            .shadow(color: UJTheme.etherCyan.opacity(0.25), radius: 8, x: 0, y: 6)
                    }

                    Image(systemName: tab.systemImage)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(isSelected ? .white : UJTheme.mistGray)
                }
                Text(tab.title)
                    .font(.system(size: 6.5, weight: .medium))
                    .foregroundColor(isSelected ? .white : UJTheme.mistGray)
            }
            .padding(.horizontal, 6)
            .accessibilityElement()
            .accessibilityLabel(Text(tab.title))
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
        .buttonStyle(.plain)
    }
}

// -----------------------------
// MARK: - Top Global Button
// -----------------------------

struct TopGlobalButton: View {
    let action: () -> Void
    let isActive: Bool

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [UJTheme.chromaticRed, UJTheme.velvetOrange], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 52, height: 52)
                    .shadow(color: UJTheme.chromaticRed.opacity(0.35), radius: 10, x: 0, y: 6)

                Image(systemName: "circle.grid.3x3.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .accessibilityLabel(Text("Global menu"))
        .accessibilityHint(Text("Open global actions like About, Jam Infuser, and Workspace"))
    }
}

// -----------------------------
// MARK: - Global Menu Modal
// -----------------------------

enum Haptics {
    static func soft() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func warning() { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func light() { UIImpactFeedbackGenerator(style: .soft).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
}

struct GlobalMenuView: View {
    @Binding var isPresented: Bool
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("UnJammed")
                        .font(.system(size: 18, weight: .bold))
                    Text("Global actions")
                        .font(.system(size: 12))
                        .foregroundColor(UJTheme.mistGray)
                }
                Spacer()
                Button(action: { withAnimation { isPresented = false } }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(UJTheme.mistGray.opacity(0.9))
                }
            }

            VStack(spacing: 12) {
                GlobalActionButton(title: "Jam Infuser") {
                    // Notify all listeners to randomize jam or palette
                    NotificationCenter.default.post(name: .jamInfuse, object: nil)
                    Haptics.soft()
                }
                GlobalActionButton(title: "Clean Workspace") {
                    // Notify listeners to reset strokes, notes, or workspace
                    NotificationCenter.default.post(name: .cleanWorkspace, object: nil)
                    Haptics.warning()
                }
                GlobalActionButton(title: "Soundless Preview") {
                    // Trigger silent preview animations
                    NotificationCenter.default.post(name: .soundlessPreview, object: nil)
                    Haptics.light()
                }
                GlobalActionButton(title: "Color Rebalancer") {
                    // Suggest harmonies / rebalance colors
                    NotificationCenter.default.post(name: .colorRebalance, object: nil)
                    Haptics.success()
                }
            }

        }
        .padding(18)
        .frame(maxWidth: 360)
        .background(BlurView(style: .systemUltraThinMaterial))
        .cornerRadius(18)
        .padding(.top, 92)
        .padding(.horizontal, 14)
        .onTapGesture { /* swallow taps */ }
        .transition(.move(edge: .top).combined(with: .opacity))
    }
}

struct GlobalActionButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: { action(); Haptics.soft() }) {
            HStack {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundColor(UJTheme.mistGray)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 14)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.03)))
        }
        .buttonStyle(.plain)
    }
}

// -----------------------------
// MARK: - BlurView (UIKit wrapper since SwiftUI's .ultraThinMaterial can't be composed everywhere)
// -----------------------------

import UIKit
struct BlurView: UIViewRepresentable {
    let style: UIBlurEffect.Style
    func makeUIView(context: Context) -> UIVisualEffectView { UIVisualEffectView(effect: UIBlurEffect(style: style)) }
    func updateUIView(_ uiView: UIVisualEffectView, context: Context) {}
}


struct RootTabView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            RootTabView()
                .previewDevice("iPhone 15")
                .preferredColorScheme(.dark)
            RootTabView()
                .previewDevice("iPhone 15")
                .preferredColorScheme(.light)
        }
    }
}
