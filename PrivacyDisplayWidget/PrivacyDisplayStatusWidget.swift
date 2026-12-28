import SwiftUI
import WidgetKit

struct PrivacyStatusEntry: TimelineEntry {
    let date: Date
    let configuration: PrivacyConfiguration
}

struct PrivacyStatusProvider: TimelineProvider {
    func placeholder(in context: Context) -> PrivacyStatusEntry {
        PrivacyStatusEntry(date: .now, configuration: .default)
    }

    func getSnapshot(in context: Context, completion: @escaping (PrivacyStatusEntry) -> Void) {
        completion(PrivacyStatusEntry(date: .now, configuration: PrivacySharedStore.loadConfiguration()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrivacyStatusEntry>) -> Void) {
        let entry = PrivacyStatusEntry(date: .now, configuration: PrivacySharedStore.loadConfiguration())
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: .now) ?? .now.addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }
}

struct PrivacyDisplayStatusWidget: Widget {
    static let kind: String = PrivacyConstants.statusWidgetKind

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: PrivacyStatusProvider()) { entry in
            PrivacyStatusWidgetView(config: entry.configuration)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Privacy Status")
        .description("Shows whether Privacy Display is ON or OFF along with current intensity and orientation.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct PrivacyStatusWidgetView: View {
    let config: PrivacyConfiguration
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let pct = Int((config.intensity * 100).rounded())

        if family == .systemSmall {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: config.isEnabled ? "eye.slash.fill" : "eye.fill")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(config.isEnabled ? .indigo : .secondary)
                    Spacer()
                    Text(config.isEnabled ? "ON" : "OFF")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            config.isEnabled ? Color.green.opacity(0.2) : Color.secondary.opacity(0.2),
                            in: Capsule()
                        )
                        .foregroundStyle(config.isEnabled ? .green : .secondary)
                }

                Spacer()

                Text("Privacy Display")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(config.isEnabled ? "\(pct)%" : "Paused")
                    .font(.title.weight(.bold).monospacedDigit())
                Text(config.orientation.title)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        } else {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Privacy Display", systemImage: config.isEnabled ? "eye.slash.fill" : "eye.fill")
                        .font(.headline)
                        .foregroundStyle(config.isEnabled ? .indigo : .secondary)

                    Text(config.isEnabled ? "Active • \(pct)% Intensity" : "Currently OFF")
                        .font(.subheadline.weight(.semibold))

                    Text("\(config.orientation.title) • \(config.shape.title)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if #available(iOS 18.0, *) {
                    Toggle(isOn: config.isEnabled, intent: TogglePrivacyDisplayIntent()) {
                        Text(config.isEnabled ? "ON" : "OFF")
                            .font(.caption.weight(.bold))
                    }
                    .toggleStyle(.button)
                    .tint(.indigo)
                }
            }
        }
    }
}
