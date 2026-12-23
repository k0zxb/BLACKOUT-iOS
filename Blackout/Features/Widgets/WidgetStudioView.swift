import SwiftUI

struct WidgetStudioView: View {
    @State private var designs = WidgetKind.allCases.map(WidgetDesign.load)

    private let columns = [GridItem(.flexible(), spacing: BK.gap), GridItem(.flexible(), spacing: BK.gap)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: BK.section) {
                    LazyVGrid(columns: columns, spacing: 20) {
                        ForEach(designs, id: \.kind) { design in
                            NavigationLink(value: design.kind) { WidgetKindCell(design: design) }
                                .buttonStyle(PressableStyle())
                                .accessibilityIdentifier("widgets.kind.\(design.kind.rawValue)")
                        }
                    }
                    WidgetGuide()
                }
                .padding(.horizontal, BK.margin)
                .padding(.top, 12)
                .padding(.bottom, 40)
            }
            .screenBackground()
            .navigationTitle("Widgets")
            .navigationDestination(for: WidgetKind.self) { WidgetEditorView(kind: $0) }
            // Also runs on return from the editor or another tab, where a theme may have restyled the widgets.
            .onAppear { designs = WidgetKind.allCases.map(WidgetDesign.load) }
        }
    }
}

private struct WidgetKindCell: View {
    let design: WidgetDesign

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            WidgetPreview(design: design, isMedium: false)
            Text(design.kind.title).font(.bkHeadline).foregroundStyle(BK.primary)
        }
        .contentShape(.rect)
    }
}

/// `WidgetFace` in a Home Screen shaped frame, with the real time and battery.
struct WidgetPreview: View {
    @Environment(DeviceMonitor.self) private var device
    let design: WidgetDesign
    let isMedium: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        TimelineView(.everyMinute) { context in
            WidgetFace(design: design, date: context.date, batteryLevel: device.batteryLevel, isCharging: device.isCharging)
        }
        .aspectRatio(isMedium ? 338.0 / 158.0 : 1, contentMode: .fit)
        .background(Color(hex: design.backgroundHex))
        .clipShape(shape)
        .overlay { shape.strokeBorder(BK.line, lineWidth: 1) }
    }
}

private struct WidgetGuide: View {
    private let steps = [
        "Touch and hold an empty part of the Home Screen.",
        "Tap Edit, then Add Widget. On iOS 17, tap the plus button instead.",
        "Search for BLACKOUT, then pick a widget and a size."
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Add to your Home Screen")
            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text("\(index + 1)").font(.bkLabel).foregroundStyle(BK.secondary)
                        Text(step).font(.bkBody).foregroundStyle(BK.primary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .card()
            Text("iOS decides when widgets refresh, so the battery level can lag behind. Tinted and clear Home Screens replace your colors. Date and battery also work on the Lock Screen.")
                .font(.footnote).foregroundStyle(BK.secondary)
        }
    }
}
