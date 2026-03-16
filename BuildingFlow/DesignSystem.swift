import SwiftUI
import UIKit

// MARK: - Color Palette
extension Color {
    static let bgPrimary    = Color(hex: "0F172A")
    static let bgCard       = Color(hex: "1E293B")
    static let bgSecondary  = Color(hex: "162032")
    static let accentOrange = Color(hex: "F97316")
    static let accentYellow = Color(hex: "FACC15")
    static let accentCyan   = Color(hex: "22D3EE")
    static let accentGreen  = Color(hex: "34D399")
    static let textPrimary  = Color.white
    static let textSecondary = Color(hex: "94A3B8")
    static let textMuted    = Color(hex: "475569")
    static let borderColor  = Color(hex: "2D3F55")

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:  (a,r,g,b) = (255,(int>>8)*17,(int>>4 & 0xF)*17,(int & 0xF)*17)
        case 6:  (a,r,g,b) = (255,int>>16,int>>8 & 0xFF,int & 0xFF)
        case 8:  (a,r,g,b) = (int>>24,int>>16 & 0xFF,int>>8 & 0xFF,int & 0xFF)
        default: (a,r,g,b) = (255,255,255,255)
        }
        self.init(.sRGB, red: Double(r)/255, green: Double(g)/255, blue: Double(b)/255, opacity: Double(a)/255)
    }
}

// MARK: - Card Modifier
struct CardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Color.bgCard)
            .cornerRadius(16)
            .shadow(color: Color.black.opacity(0.25), radius: 8, x: 0, y: 4)
    }
}

extension View {
    func cardStyle() -> some View { modifier(CardModifier()) }

    func placeholder<C: View>(when show: Bool, alignment: Alignment = .leading, @ViewBuilder content: () -> C) -> some View {
        ZStack(alignment: alignment) { content().opacity(show ? 1 : 0); self }
    }
}

// MARK: - Button Styles
struct PrimaryButtonStyle: ButtonStyle {
    var color: Color = .accentOrange
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(LinearGradient(colors: [color, color.opacity(0.75)], startPoint: .topLeading, endPoint: .bottomTrailing))
            .cornerRadius(14)
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundColor(.accentCyan)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color.accentCyan.opacity(0.12))
            .cornerRadius(14)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.accentCyan.opacity(0.4), lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct SmallButtonStyle: ButtonStyle {
    var color: Color = .accentOrange
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(color)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(color.opacity(0.15))
            .cornerRadius(10)
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Reusable Components

struct BFTextField: View {
    var placeholder: String
    @Binding var text: String
    var icon: String? = nil
    var keyboardType: UIKeyboardType = .default

    var body: some View {
        HStack(spacing: 12) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.system(size: 15))
                    .foregroundColor(.textSecondary)
                    .frame(width: 20)
            }
            TextField("", text: $text)
                .placeholder(when: text.isEmpty) { Text(placeholder).foregroundColor(.textMuted) }
                .foregroundColor(.textPrimary)
                .keyboardType(keyboardType)
        }
        .padding(14)
        .background(Color.bgSecondary)
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.borderColor, lineWidth: 1))
    }
}

struct BFTextEditor: View {
    var placeholder: String
    @Binding var text: String

    var body: some View {
        ZStack(alignment: .topLeading) {
            if text.isEmpty {
                Text(placeholder)
                    .foregroundColor(.textMuted)
                    .padding(.horizontal, 14)
                    .padding(.top, 14)
            }
            TextEditor(text: $text)
                .foregroundColor(.textPrimary)
                .padding(10)
                .background(Color.clear)
                .frame(minHeight: 80)
        }
        .background(Color.bgSecondary)
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.borderColor, lineWidth: 1))
    }
}

struct StatCard: View {
    var title: String
    var value: String
    var icon: String
    var color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(color)
                Spacer()
            }
            Text(value)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.textSecondary)
        }
        .padding(14)
        .cardStyle()
    }
}

struct SectionHeader: View {
    var title: String
    var actionLabel: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.textPrimary)
            Spacer()
            if let label = actionLabel {
                Button(label) { action?() }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.accentCyan)
            }
        }
    }
}

struct StatusBadge: View {
    var text: String
    var color: Color

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.2))
            .cornerRadius(8)
    }
}

struct BFProgressBar: View {
    var progress: Double
    var color: Color = .accentGreen
    var height: CGFloat = 6

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: height/2).fill(Color.textMuted.opacity(0.25)).frame(height: height)
                RoundedRectangle(cornerRadius: height/2)
                    .fill(LinearGradient(colors: [color, color.opacity(0.7)], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(0, g.size.width * min(1, max(0, progress))), height: height)
            }
        }
        .frame(height: height)
    }
}

struct EmptyStateView: View {
    var icon: String
    var title: String
    var subtitle: String
    var buttonTitle: String
    var action: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: icon)
                .font(.system(size: 52, weight: .light))
                .foregroundColor(.textMuted)
            VStack(spacing: 8) {
                Text(title).font(.system(size: 20, weight: .bold)).foregroundColor(.textPrimary)
                Text(subtitle).font(.system(size: 14)).foregroundColor(.textSecondary).multilineTextAlignment(.center)
            }
            Button(buttonTitle, action: action)
                .buttonStyle(PrimaryButtonStyle())
                .frame(maxWidth: 220)
            Spacer()
        }
        .padding(.horizontal, 40)
    }
}
