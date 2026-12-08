import SwiftUI

struct CrystalRingView: View {
    @StateObject private var viewModel = CrystalRingViewModel()
    @State private var pulse = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: LabTheme.Spacing.lg) {
                strikeStage
                setup
                if !viewModel.taps.isEmpty {
                    sessionLog
                }
            }
            .padding(.horizontal, LabTheme.Spacing.md)
            .padding(.top, LabTheme.Spacing.sm)
            .padding(.bottom, 110)
        }
        .scrollContentBackground(.hidden)
        .background(Color.clear)
    }

    private var strikeStage: some View {
        HarvestPanel {
            VStack(spacing: 16) {
                crystal
                    .onTapGesture { viewModel.strike() }
                    .accessibilityLabel("Strike the crystal")
                    .accessibilityAddTraits(.isButton)

                VStack(spacing: 8) {
                    Text(viewModel.headline)
                        .font(LabFont.display(32))
                        .foregroundStyle(LabColor.ink)
                        .multilineTextAlignment(.center)
                    if let score = viewModel.lastScore {
                        Text("\(score)")
                            .font(LabFont.mono(40))
                            .foregroundStyle(LabColor.glacier)
                            .contentTransition(.numericText())
                            .accessibilityLabel("Ring score \(score)")
                    }
                    Text(viewModel.reading)
                        .font(LabFont.body(15))
                        .foregroundStyle(LabColor.inkSoft)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .animation(LabTheme.Motion.soft, value: viewModel.lastScore)

                bandScale
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var crystal: some View {
        ZStack {
            Image("crystal_facet")
                .resizable()
                .scaledToFill()
                .frame(width: 196, height: 196)
                .clipShape(Circle())
                .overlay(
                    Circle().stroke(
                        LinearGradient(
                            colors: [.white, LabColor.cyanIce],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 2
                    )
                )
                .shadow(color: LabColor.glacier.opacity(0.35), radius: 22, y: 10)
                .scaleEffect(pulse ? 1.03 : 0.98)

            ForEach(0..<3, id: \.self) { ring in
                Circle()
                    .stroke(LabColor.cyanIce.opacity(0.5 - Double(ring) * 0.12), lineWidth: 2)
                    .frame(width: 168 + CGFloat(ring) * 34, height: 168 + CGFloat(ring) * 34)
                    .scaleEffect(viewModel.isListening ? 1.18 + CGFloat(ring) * 0.06 : 0.86)
                    .opacity(viewModel.isListening ? 0 : 0.75)
                    .animation(
                        .easeOut(duration: 0.7).delay(Double(ring) * 0.08),
                        value: viewModel.rippleToken
                    )
            }
        }
        .frame(height: 230)
        .contentShape(Circle())
        .onAppear {
            withAnimation(LabTheme.Motion.pulse) { pulse = true }
        }
    }

    private var bandScale: some View {
        HStack(spacing: 6) {
            ForEach(RingBand.allCases) { band in
                let active = viewModel.band == band
                VStack(spacing: 6) {
                    Capsule()
                        .fill(active ? LabColor.glacier : LabColor.frost.opacity(0.9))
                        .frame(height: 8)
                    Text(band.title)
                        .font(LabFont.caption(11))
                        .foregroundStyle(active ? LabColor.glacier : LabColor.inkSoft)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(viewModel.band.map { "Band \($0.title)" } ?? "No ring yet")
    }

    private var setup: some View {
        HarvestPanel {
            VStack(alignment: .leading, spacing: 14) {
                Text("What you are ringing")
                    .font(LabFont.title(18))
                    .foregroundStyle(LabColor.ink)

                HStack(spacing: 8) {
                    ForEach(IceShape.allCases) { shape in
                        HarvestMoldTile(shape: shape, selected: viewModel.shape == shape) {
                            withAnimation(LabTheme.Motion.quick) { viewModel.shape = shape }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }

                VStack(spacing: 8) {
                    ForEach(StrikeTool.allCases) { tool in
                        toolRow(tool)
                    }
                }
            }
        }
    }

    private func toolRow(_ tool: StrikeTool) -> some View {
        let selected = viewModel.tool == tool
        return Button {
            withAnimation(LabTheme.Motion.quick) { viewModel.tool = tool }
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(tool.title)
                        .font(LabFont.body(15))
                        .foregroundStyle(LabColor.ink)
                    Text(tool.detail)
                        .font(LabFont.caption(12))
                        .foregroundStyle(LabColor.inkSoft)
                }
                Spacer()
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(LabColor.glacier)
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(selected ? Color.white.opacity(0.95) : Color.white.opacity(0.4))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(selected ? LabColor.glacier.opacity(0.45) : Color.clear, lineWidth: 1.2)
            )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var sessionLog: some View {
        HarvestPanel {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("This sitting")
                            .font(LabFont.title(18))
                            .foregroundStyle(LabColor.ink)
                        Text(sessionSummary)
                            .font(LabFont.caption(12))
                            .foregroundStyle(LabColor.inkSoft)
                    }
                    Spacer()
                    Button("Clear") {
                        withAnimation(LabTheme.Motion.soft) { viewModel.clearHistory() }
                    }
                    .font(LabFont.button(14))
                    .foregroundStyle(LabColor.coral)
                }

                ForEach(viewModel.taps.prefix(8)) { tap in
                    HStack(spacing: 10) {
                        Text(RingBand.from(score: tap.score).title)
                            .font(LabFont.caption(11))
                            .foregroundStyle(LabColor.glacier)
                            .frame(width: 58, alignment: .leading)
                        Text(tap.shape.title)
                            .font(LabFont.body(14))
                            .foregroundStyle(LabColor.ink)
                        Text(tap.tool.title)
                            .font(LabFont.caption(12))
                            .foregroundStyle(LabColor.inkSoft)
                        Spacer()
                        Text("\(tap.score)")
                            .font(LabFont.button(15))
                            .foregroundStyle(LabColor.ink)
                    }
                }
            }
        }
    }

    private var sessionSummary: String {
        let count = viewModel.taps.count
        let best = viewModel.bestScore.map(String.init) ?? "—"
        let average = viewModel.averageScore.map(String.init) ?? "—"
        return "\(count) strikes · best \(best) · average \(average) · \(viewModel.drift.title.lowercased())"
    }
}
