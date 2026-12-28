import SwiftUI

struct SettingSliderRow: View {
    let title: String
    let subtitle: String?
    let systemImage: String
    let tint: Color
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double?
    let formattedValue: String
    var onEditingEnd: (() -> Void)? = nil

    init(
        title: String,
        subtitle: String? = nil,
        systemImage: String,
        tint: Color = .indigo,
        value: Binding<Double>,
        range: ClosedRange<Double> = 0...1,
        step: Double? = nil,
        formattedValue: String,
        onEditingEnd: (() -> Void)? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.tint = tint
        self._value = value
        self.range = range
        self.step = step
        self.formattedValue = formattedValue
        self.onEditingEnd = onEditingEnd
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(tint, in: RoundedRectangle(cornerRadius: 7, style: .continuous))

                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.body)
                    if let subtitle {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                Text(formattedValue)
                    .font(.subheadline.monospacedDigit().weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            Group {
                if let step {
                    Slider(value: $value, in: range, step: step) { editing in
                        if !editing { onEditingEnd?() }
                    }
                } else {
                    Slider(value: $value, in: range) { editing in
                        if !editing { onEditingEnd?() }
                    }
                }
            }
            .tint(tint)
        }
        .padding(.vertical, 4)
    }
}
