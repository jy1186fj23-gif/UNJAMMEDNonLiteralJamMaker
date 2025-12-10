import SwiftUI

struct MixerPreviewView: View {
    let fragments: [FragmentModel]
    let pulse: Bool
    let time: Double
    
    var body: some View {
        GeometryReader { g in
            ZStack {
                
                // layered radial gradients from fragments
                ForEach(Array(fragments.enumerated()), id: \.1.id) { index, fragment in
                    FragmentGradientView(index: index,
                                         fragment: fragment,
                                         pulse: pulse,
                                         time: time)
                }

                 
                // subtle overlay noise shimmer (simulated with moving rectangles)
                ForEach(0..<5, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.white.opacity(0.006))
                        .frame(width: g.size.width * 0.6, height: 18)
                        .rotationEffect(.degrees(Double(i) * 8 + sin(time * 0.8 + Double(i)) * 6))
                        .offset(x: CGFloat(sin(time * (0.2 + Double(i) * 0.05)) * 80), y: CGFloat(Double(i - 2) * 28))
                        .blendMode(.overlay)
                }
                 
            }
            .clipped()
        }
    }
}
struct FragmentGradientView: View {
    let index: Int
    let fragment: FragmentModel
    let pulse: Bool
    let time: Double

    var body: some View {
        let scale = 0.6 + Double(index) * 0.25
        let t1 = time * (0.4 + Double(index) * 0.1)
        let t2 = time * (0.3 + Double(index) * 0.12)

        let xOffset = sin(t1 + fragment.motionSeed * 6.28) * 24
        let yOffset = cos(t2 + fragment.motionSeed * 4.12) * 18

        let innerOpacity = pulse ? 0.14 : 0.06

        return RadialGradient(
            stops: [
                Gradient.Stop(
                    color: fragment.baseColor
                        .opacity(0.18 + innerOpacity),
                    location: 0.0
                ),
                Gradient.Stop(
                    color: fragment.baseColor.opacity(0.03),
                    location: 0.6
                )
            ],
            center: .center,
            startRadius: 10,
            endRadius: CGFloat(120 * scale)
        )
        .blendMode(.screen)
        .offset(x: CGFloat(xOffset), y: CGFloat(yOffset))
        .scaleEffect(pulse ? 1.03 : 1.0)
        .animation(.easeInOut(duration: 0.9), value: pulse)
    }
}
