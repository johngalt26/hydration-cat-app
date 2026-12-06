import SwiftUI

/// Floating cat character — Phase 1 uses emoji + animation as placeholder.
/// Replace with Lottie/SpriteKit assets in v1.1.
struct CatSpriteView: View {
    let viewModel: CatViewModel

    var body: some View {
        ZStack {
            catEmoji
                .scaleEffect(viewModel.isVisible ? 1.0 : 0.1)
                .opacity(viewModel.isVisible ? 1.0 : 0)
                .animation(.spring(response: 0.4, dampingFraction: 0.6), value: viewModel.isVisible)
        }
        .frame(width: 120, height: 140)
        .onTapGesture {
            viewModel.confirm()
        }
    }

    @ViewBuilder
    private var catEmoji: some View {
        VStack(spacing: 4) {
            Text(emojiForMood)
                .font(.system(size: 64))
                .modifier(MoodAnimation(mood: viewModel.mood))

            if viewModel.mood == .wave || viewModel.mood == .sad {
                Text(captionForMood)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(Color.black.opacity(0.65))
                    )
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: viewModel.mood)
    }

    private var emojiForMood: String {
        switch viewModel.mood {
        case .idle:  "🐱"
        case .wave:  "🐱"
        case .happy: "😸"
        case .sad:   "🙀"
        }
    }

    private var captionForMood: String {
        switch viewModel.mood {
        case .wave:  "Time to drink! 💧"
        case .sad:   "Please drink water! 😿"
        default:     ""
        }
    }
}

/// Wiggle/bounce animation based on mood
private struct MoodAnimation: ViewModifier {
    let mood: CatMood
    @State private var animate = false

    func body(content: Content) -> some View {
        content
            .rotationEffect(.degrees(animate ? wiggleAngle : 0))
            .scaleEffect(animate ? pulseScale : 1.0)
            .onAppear { triggerAnimation() }
            .onChange(of: mood) { triggerAnimation() }
    }

    private var wiggleAngle: Double {
        switch mood {
        case .wave: 15
        case .sad: -8
        default: 0
        }
    }

    private var pulseScale: Double {
        switch mood {
        case .happy: 1.15
        default: 1.0
        }
    }

    private func triggerAnimation() {
        animate = false
        guard mood == .wave || mood == .happy || mood == .sad else { return }
        withAnimation(.easeInOut(duration: 0.3).repeatCount(mood == .happy ? 2 : 3, autoreverses: true)) {
            animate = true
        }
    }
}
