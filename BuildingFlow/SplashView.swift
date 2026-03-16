import SwiftUI

struct SplashView: View {
    var onComplete: () -> Void

    @State private var scale: CGFloat = 0.4
    @State private var opacity: Double = 0
    @State private var iconRotation: Double = -30
    @State private var textOpacity: Double = 0
    @State private var particlesVisible = false
    @State private var ringScale: CGFloat = 0.3
    @State private var ringOpacity: Double = 0.8

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()

            // Animated background rings
            ForEach(0..<3) { i in
                Circle()
                    .stroke(
                        LinearGradient(
                            colors: [Color.accentOrange.opacity(0.3), Color.accentCyan.opacity(0.1)],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.5
                    )
                    .frame(width: CGFloat(180 + i * 80), height: CGFloat(180 + i * 80))
                    .scaleEffect(particlesVisible ? 1 + CGFloat(i) * 0.15 : 0.2)
                    .opacity(particlesVisible ? Double(3 - i) * 0.15 : 0)
                    .animation(
                        .spring(response: 0.8, dampingFraction: 0.6).delay(Double(i) * 0.15),
                        value: particlesVisible
                    )
            }

            // Particle dots
            ForEach(0..<8) { i in
                let angle = Double(i) * 45.0
                let radius: CGFloat = 110
                Circle()
                    .fill(i % 2 == 0 ? Color.accentOrange : Color.accentCyan)
                    .frame(width: 5, height: 5)
                    .offset(
                        x: particlesVisible ? CGFloat(cos(angle * .pi / 180)) * radius : 0,
                        y: particlesVisible ? CGFloat(sin(angle * .pi / 180)) * radius : 0
                    )
                    .opacity(particlesVisible ? 0.7 : 0)
                    .animation(
                        .spring(response: 0.9, dampingFraction: 0.5).delay(0.3 + Double(i) * 0.05),
                        value: particlesVisible
                    )
            }

            VStack(spacing: 24) {
                // Logo
                ZStack {
                    RoundedRectangle(cornerRadius: 28)
                        .fill(
                            LinearGradient(
                                colors: [Color.accentOrange, Color(hex: "DC4400")],
                                startPoint: .topLeading, endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 100, height: 100)
                        .shadow(color: Color.accentOrange.opacity(0.5), radius: 20, x: 0, y: 8)

                    Image(systemName: "building.2.crop.circle.fill")
                        .font(.system(size: 52, weight: .semibold))
                        .foregroundColor(.white)
                        .rotationEffect(.degrees(iconRotation))
                }
                .scaleEffect(scale)
                .opacity(opacity)

                VStack(spacing: 6) {
                    Text("Building Flow")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    Text("Smart renovation planner")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(.textSecondary)
                        .kerning(1.2)
                }
                .opacity(textOpacity)
                .offset(y: textOpacity == 0 ? 20 : 0)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.6).delay(0.2)) {
                scale = 1.0
                opacity = 1
                iconRotation = 0
            }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.5)) {
                textOpacity = 1
            }
            withAnimation(.spring(response: 1.0, dampingFraction: 0.5).delay(0.4)) {
                particlesVisible = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
                withAnimation(.easeInOut(duration: 0.4)) {
                    opacity = 0
                    textOpacity = 0
                    particlesVisible = false
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                    onComplete()
                }
            }
        }
    }
}
