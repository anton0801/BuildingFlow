import SwiftUI

struct CalculatorsView: View {
    @State private var selectedCalc = 0

    private let calcs = ["Area", "Volume", "Paint", "Tile", "Concrete"]
    private let icons = ["square", "cube", "paintbrush", "square.grid.3x3", "car.garage"]

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()

            VStack(spacing: 0) {
                // Tab selector
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(calcs.enumerated()), id: \.offset) { i, name in
                            Button {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { selectedCalc = i }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: icons[i]).font(.system(size: 13))
                                    Text(name).font(.system(size: 14, weight: .semibold))
                                }
                                .foregroundColor(selectedCalc == i ? .white : .textSecondary)
                                .padding(.horizontal, 14).padding(.vertical, 10)
                                .background(selectedCalc == i ? Color.accentCyan : Color.bgCard)
                                .cornerRadius(12)
                            }
                        }
                    }
                    .padding(.horizontal, 20).padding(.vertical, 12)
                }

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        switch selectedCalc {
                        case 0: AreaCalculator()
                        case 1: VolumeCalculator()
                        case 2: PaintCalculator()
                        case 3: TileCalculator()
                        case 4: ConcreteCalculator()
                        default: EmptyView()
                        }
                        Spacer(minLength: 80)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                }
            }
        }
        .navigationTitle("Calculators")
        .navigationBarTitleDisplayMode(.large)
    }
}

// MARK: - Area Calculator
struct AreaCalculator: View {
    @State private var length = ""
    @State private var width = ""

    var result: Double? {
        guard let l = Double(length), let w = Double(width), l > 0, w > 0 else { return nil }
        return l * w
    }

    var body: some View {
        CalcCard(title: "Area Calculator", icon: "square", color: .accentCyan) {
            CalcField(label: "Length (m)", value: $length)
            CalcField(label: "Width (m)", value: $width)
            if let r = result {
                CalcResult(label: "Area", value: String(format: "%.2f m²", r), color: .accentCyan)
            }
        }
    }
}

// MARK: - Volume Calculator
struct VolumeCalculator: View {
    @State private var length = ""
    @State private var width = ""
    @State private var height = ""

    var result: Double? {
        guard let l = Double(length), let w = Double(width), let h = Double(height), l > 0, w > 0, h > 0 else { return nil }
        return l * w * h
    }

    var body: some View {
        CalcCard(title: "Volume Calculator", icon: "cube", color: .accentYellow) {
            CalcField(label: "Length (m)", value: $length)
            CalcField(label: "Width (m)", value: $width)
            CalcField(label: "Height (m)", value: $height)
            if let r = result {
                CalcResult(label: "Volume", value: String(format: "%.2f m³", r), color: .accentYellow)
            }
        }
    }
}

// MARK: - Paint Calculator
struct PaintCalculator: View {
    @State private var wallWidth = ""
    @State private var wallHeight = ""
    @State private var coverage = "10"
    @State private var coats = "2"
    @State private var deductWindows = false
    @State private var windowCount = ""

    var result: Double? {
        guard let w = Double(wallWidth), let h = Double(wallHeight),
              let cov = Double(coverage), let c = Double(coats),
              w > 0, h > 0, cov > 0, c > 0 else { return nil }
        var area = w * h * c
        if deductWindows, let wc = Double(windowCount) {
            area -= wc * 1.8 // avg window 0.9×2.0m
        }
        return area / cov
    }

    var body: some View {
        CalcCard(title: "Paint Calculator", icon: "paintbrush", color: .accentOrange) {
            CalcField(label: "Wall Width (m)", value: $wallWidth)
            CalcField(label: "Wall Height (m)", value: $wallHeight)
            CalcField(label: "Coverage (m²/L)", value: $coverage)
            CalcField(label: "Number of Coats", value: $coats)

            Toggle(isOn: $deductWindows) {
                Text("Deduct Windows/Doors")
                    .font(.system(size: 14)).foregroundColor(.textPrimary)
            }
            .tint(.accentOrange)
            .padding(12)
            .background(Color.bgSecondary)
            .cornerRadius(12)

            if deductWindows {
                CalcField(label: "Number of Windows/Doors", value: $windowCount)
            }

            if let r = result {
                CalcResult(label: "Paint Needed", value: String(format: "%.1f L", r), color: .accentOrange)
                if r > 0 {
                    let cans = Int(ceil(r / 2.5))
                    Text("≈ \(cans) × 2.5L cans")
                        .font(.system(size: 14)).foregroundColor(.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
            }
        }
    }
}

// MARK: - Tile Calculator
struct TileCalculator: View {
    @State private var roomWidth = ""
    @State private var roomHeight = ""
    @State private var tileWidth = ""
    @State private var tileHeight = ""
    @State private var waste = "10"

    var tilesNeeded: Int? {
        guard let rw = Double(roomWidth), let rh = Double(roomHeight),
              let tw = Double(tileWidth), let th = Double(tileHeight),
              rw > 0, rh > 0, tw > 0, th > 0 else { return nil }
        let roomArea = rw * rh
        let tileAreaM2 = (tw / 100) * (th / 100)
        guard tileAreaM2 > 0 else { return nil }
        let wasteMultiplier = 1 + (Double(waste) ?? 10) / 100
        return Int(ceil(roomArea / tileAreaM2 * wasteMultiplier))
    }

    var areaM2: Double? {
        guard let rw = Double(roomWidth), let rh = Double(roomHeight), rw > 0, rh > 0 else { return nil }
        return rw * rh
    }

    var body: some View {
        CalcCard(title: "Tile Calculator", icon: "square.grid.3x3", color: .accentCyan) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Room dimensions (m)").font(.system(size: 12)).foregroundColor(.textSecondary)
                HStack(spacing: 10) {
                    CalcField(label: "Width", value: $roomWidth)
                    CalcField(label: "Height/Length", value: $roomHeight)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Tile size (cm)").font(.system(size: 12)).foregroundColor(.textSecondary)
                HStack(spacing: 10) {
                    CalcField(label: "Width cm", value: $tileWidth)
                    CalcField(label: "Height cm", value: $tileHeight)
                }
            }
            CalcField(label: "Waste % (e.g. 10)", value: $waste)
            if let t = tilesNeeded, let a = areaM2 {
                CalcResult(label: "Tiles Needed", value: "\(t) pcs", color: .accentCyan)
                Text("Floor area: \(String(format: "%.2f", a)) m²")
                    .font(.system(size: 13)).foregroundColor(.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
        }
    }
}

// MARK: - Concrete Calculator
struct ConcreteCalculator: View {
    @State private var length = ""
    @State private var width = ""
    @State private var depth = ""
    @State private var selectedMix = 0

    let mixes = ["M100 (1:3:6)", "M150 (1:2:5)", "M200 (1:1.5:3)", "M250 (1:1:2)", "M300 (1:0.75:1.5)"]
    let cementPerM3: [Double] = [220, 270, 335, 390, 450]

    var volume: Double? {
        guard let l = Double(length), let w = Double(width), let d = Double(depth),
              l > 0, w > 0, d > 0 else { return nil }
        return l * w * (d / 100)
    }

    var body: some View {
        CalcCard(title: "Concrete Calculator", icon: "square.stack.3d.down.right", color: .accentGreen) {
            CalcField(label: "Length (m)", value: $length)
            CalcField(label: "Width (m)", value: $width)
            CalcField(label: "Depth (cm)", value: $depth)

            VStack(alignment: .leading, spacing: 8) {
                Text("Concrete Mix").font(.system(size: 13)).foregroundColor(.textSecondary)
                Picker("Mix", selection: $selectedMix) {
                    ForEach(Array(mixes.enumerated()), id: \.offset) { i, m in
                        Text(m).tag(i)
                    }
                }
                .pickerStyle(SegmentedPickerStyle())
                .colorScheme(.dark)
            }

            if let v = volume {
                CalcResult(label: "Concrete Volume", value: String(format: "%.3f m³", v), color: .accentGreen)
                let cement = v * cementPerM3[selectedMix]
                HStack(spacing: 20) {
                    miniResult(label: "Cement", value: String(format: "%.0f kg", cement), icon: "bag")
                    miniResult(label: "Bags (50kg)", value: String(format: "%.0f", ceil(cement / 50)), icon: "shippingbox")
                }
            }
        }
    }

    func miniResult(label: String, value: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 13)).foregroundColor(.accentGreen)
            VStack(alignment: .leading, spacing: 1) {
                Text(value).font(.system(size: 14, weight: .bold)).foregroundColor(.textPrimary)
                Text(label).font(.system(size: 11)).foregroundColor(.textSecondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(10)
        .background(Color.bgSecondary)
        .cornerRadius(10)
    }
}

// MARK: - Shared Calculator Components

struct CalcCard<Content: View>: View {
    var title: String
    var icon: String
    var color: Color
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(color)
                Text(title)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.textPrimary)
            }
            Divider().background(Color.borderColor)
            content
        }
        .padding(20)
        .cardStyle()
        .padding(.bottom, 16)
    }
}

struct CalcField: View {
    var label: String
    @Binding var value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.textSecondary)
            TextField("0", text: $value)
                .keyboardType(.decimalPad)
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(.textPrimary)
                .padding(12)
                .background(Color.bgSecondary)
                .cornerRadius(12)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.borderColor, lineWidth: 1))
        }
    }
}

struct CalcResult: View {
    var label: String
    var value: String
    var color: Color

    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.textSecondary)
            Spacer()
            Text(value)
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(color)
        }
        .padding(16)
        .background(color.opacity(0.1))
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(color.opacity(0.3), lineWidth: 1))
    }
}
