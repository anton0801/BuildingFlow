import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var appState: AppState
    @State private var currentPage = 0
    @State private var dragOffset: CGFloat = 0

    private let pages: [OnboardingPage] = [
        OnboardingPage(
            title: "Plan Renovation Clearly",
            subtitle: "Break your renovation into rooms and stages.",
            icon: "house.and.flag",
            accentColor: Color(hex: "22D3EE"),
            illustration: AnyView(RoomSchemaIllustration())
        ),
        OnboardingPage(
            title: "Track Tasks & Materials",
            subtitle: "Keep all tasks and materials organized in one place.",
            icon: "checklist",
            accentColor: Color(hex: "F97316"),
            illustration: AnyView(TasksIllustration())
        ),
        OnboardingPage(
            title: "Control Your Budget",
            subtitle: "Track spending and avoid budget overruns.",
            icon: "chart.bar.fill",
            accentColor: Color(hex: "34D399"),
            illustration: AnyView(BudgetIllustration())
        )
    ]

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()

            VStack(spacing: 0) {
                // Skip
                HStack {
                    Spacer()
                    if currentPage < pages.count - 1 {
                        Button("Skip") {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                currentPage = pages.count - 1
                            }
                        }
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(.textSecondary)
                        .padding(.horizontal, 24)
                        .padding(.top, 16)
                    }
                }

                // Pages
                TabView(selection: $currentPage) {
                    ForEach(Array(pages.enumerated()), id: \.offset) { index, page in
                        OnboardingPageView(page: page, isActive: currentPage == index)
                            .tag(index)
                    }
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                .gesture(
                    DragGesture()
                        .onChanged { dragOffset = $0.translation.width }
                        .onEnded { value in
                            dragOffset = 0
                            let threshold: CGFloat = 50
                            if value.translation.width < -threshold && currentPage < pages.count - 1 {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { currentPage += 1 }
                            } else if value.translation.width > threshold && currentPage > 0 {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { currentPage -= 1 }
                            }
                        }
                )

                // Dots + Button
                VStack(spacing: 28) {
                    HStack(spacing: 8) {
                        ForEach(0..<pages.count, id: \.self) { i in
                            Capsule()
                                .fill(i == currentPage ? pages[currentPage].accentColor : Color.textMuted.opacity(0.4))
                                .frame(width: i == currentPage ? 24 : 8, height: 8)
                                .animation(.spring(response: 0.4, dampingFraction: 0.7), value: currentPage)
                        }
                    }

                    if currentPage < pages.count - 1 {
                        Button("Next") {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { currentPage += 1 }
                        }
                        .buttonStyle(PrimaryButtonStyle(color: pages[currentPage].accentColor))
                        .padding(.horizontal, 32)
                        .transition(.opacity)
                    } else {
                        Button("Start Building") {
                            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                                appState.hasCompletedOnboarding = true
                            }
                        }
                        .buttonStyle(PrimaryButtonStyle(color: pages[currentPage].accentColor))
                        .padding(.horizontal, 32)
                        .transition(.opacity)
                    }
                }
                .padding(.bottom, 48)
                .animation(.spring(response: 0.4, dampingFraction: 0.7), value: currentPage)
            }
        }
    }
}

struct OnboardingPage {
    var title: String
    var subtitle: String
    var icon: String
    var accentColor: Color
    var illustration: AnyView
}

struct OnboardingPageView: View {
    var page: OnboardingPage
    var isActive: Bool
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 40) {
            Spacer()

            // Illustration
            ZStack {
                Circle()
                    .fill(page.accentColor.opacity(0.08))
                    .frame(width: 260, height: 260)
                Circle()
                    .fill(page.accentColor.opacity(0.05))
                    .frame(width: 200, height: 200)
                page.illustration
                    .frame(width: 180, height: 180)
            }
            .scaleEffect(appeared ? 1 : 0.7)
            .opacity(appeared ? 1 : 0)

            // Text
            VStack(spacing: 14) {
                Text(page.title)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.textPrimary)
                    .multilineTextAlignment(.center)

                Text(page.subtitle)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundColor(.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 32)
            }
            .offset(y: appeared ? 0 : 30)
            .opacity(appeared ? 1 : 0)

            Spacer()
            Spacer()
        }
        .onAppear {
            guard isActive else { return }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.1)) { appeared = true }
        }
        .onChange(of: isActive) { active in
            appeared = false
            if active {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.05)) { appeared = true }
            }
        }
    }
}

// MARK: - Illustrations

struct RoomSchemaIllustration: View {
    var body: some View {
        ZStack {
            // Apartment floor plan
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.accentCyan, lineWidth: 2.5)
                .frame(width: 130, height: 110)

            // Inner walls
            Path { p in
                p.move(to: CGPoint(x: -65, y: 0))
                p.addLine(to: CGPoint(x: 30, y: 0))
            }
            .stroke(Color.accentCyan.opacity(0.7), lineWidth: 2)

            Path { p in
                p.move(to: CGPoint(x: 30, y: -55))
                p.addLine(to: CGPoint(x: 30, y: 55))
            }
            .stroke(Color.accentCyan.opacity(0.7), lineWidth: 2)

            // Room labels
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    Text("K").font(.system(size: 11, weight: .semibold)).foregroundColor(.accentCyan).frame(width: 60, height: 55)
                    Text("B").font(.system(size: 11, weight: .semibold)).foregroundColor(.accentYellow).frame(width: 70, height: 55)
                }
                HStack(spacing: 0) {
                    Text("LR").font(.system(size: 11, weight: .semibold)).foregroundColor(.accentGreen).frame(width: 60, height: 55)
                    Text("BR").font(.system(size: 11, weight: .semibold)).foregroundColor(.accentOrange).frame(width: 70, height: 55)
                }
            }
            .frame(width: 130, height: 110)
        }
    }
}

struct TasksIllustration: View {
    var body: some View {
        VStack(spacing: 10) {
            ForEach(0..<3) { i in
                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(i == 0 ? Color.accentGreen : i == 1 ? Color.accentOrange : Color.accentCyan.opacity(0.4))
                            .frame(width: 20, height: 20)
                        if i == 0 {
                            Image(systemName: "checkmark")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                        }
                    }
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.bgCard)
                        .frame(width: CGFloat(90 - i * 15), height: 16)
                        .overlay(
                            HStack {
                                RoundedRectangle(cornerRadius: 3).fill(Color.textMuted.opacity(0.5)).frame(width: CGFloat(60 - i * 10), height: 6)
                                Spacer()
                            }.padding(.horizontal, 8)
                        )
                }
            }
            HStack(spacing: 6) {
                ForEach(0..<3) { i in
                    RoundedRectangle(cornerRadius: 8)
                        .fill([Color.accentOrange, Color.accentCyan, Color.accentGreen][i].opacity(0.3))
                        .frame(width: 44, height: 44)
                        .overlay(
                            Image(systemName: ["cube.box", "paintbrush", "wrench"][i])
                                .font(.system(size: 16))
                                .foregroundColor([Color.accentOrange, Color.accentCyan, Color.accentGreen][i])
                        )
                }
            }
            .padding(.top, 4)
        }
    }
}

struct BudgetIllustration: View {
    let bars: [(CGFloat, Color)] = [(0.4, .accentOrange), (0.65, .accentGreen), (0.55, .accentCyan), (0.8, .accentOrange), (0.3, .accentGreen)]

    var body: some View {
        VStack(spacing: 12) {
            // Progress ring
            ZStack {
                Circle()
                    .stroke(Color.bgCard, lineWidth: 12)
                    .frame(width: 80, height: 80)
                Circle()
                    .trim(from: 0, to: 0.65)
                    .stroke(
                        LinearGradient(colors: [.accentGreen, .accentCyan], startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 12, lineCap: .round)
                    )
                    .frame(width: 80, height: 80)
                    .rotationEffect(.degrees(-90))
                Text("65%")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.textPrimary)
            }
            // Bar chart
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(Array(bars.enumerated()), id: \.offset) { _, bar in
                    RoundedRectangle(cornerRadius: 4)
                        .fill(bar.1.opacity(0.8))
                        .frame(width: 18, height: bar.0 * 50)
                }
            }
        }
    }
}
