import SwiftUI

struct LivePreviewCard: View {
    let config: PrivacyConfiguration
    let effectiveIntensity: Double
    let effectiveDimming: Double
    let rollDegrees: Double
    let tiltBoost: Double
    var detectedFaceCount: Int = 0
    var isShoulderShieldActive: Bool = false
    var isExtraPersonActive: Bool = false

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Label("Live Preview", systemImage: "iphone")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                StatusBadge(
                    isEnabled: config.isEnabled,
                    intensity: effectiveIntensity,
                    isAlert: isExtraPersonActive
                )
            }

            ZStack {
                // Realistic sample phone content to preview readability vs masking.
                SamplePhoneScreen()
                    .frame(maxWidth: .infinity)
                    .frame(height: 196)

                PrivacyOverlayView(
                    config: config,
                    effectiveIntensity: effectiveIntensity,
                    effectiveDimming: effectiveDimming,
                    isShoulderShieldActive: isShoulderShieldActive,
                    detectedFaceCount: detectedFaceCount
                )
                .frame(maxWidth: .infinity)
                .frame(height: 196)
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(.primary.opacity(0.14), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.12), radius: 10, y: 4)

            if config.tiltAutoPrivacy {
                HStack(spacing: 6) {
                    Image(systemName: "gyroscope")
                        .font(.caption)
                    Text("Roll: \(Int(rollDegrees.rounded()))°")
                        .font(.caption.monospacedDigit())
                    if tiltBoost > 0.05 {
                        Text("• Auto-dim +\(Int((tiltBoost * 100).rounded()))%")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.indigo)
                    } else {
                        Text("• Tilt phone sideways to boost")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .foregroundStyle(.secondary)
            }

            if config.shoulderSurfingEnabled {
                HStack(spacing: 6) {
                    Image(systemName: isExtraPersonActive ? "person.2.fill" : "person.fill.checkmark")
                        .font(.caption)
                        .foregroundStyle(isExtraPersonActive ? .red : .green)
                    Text("Faces in view: \(detectedFaceCount)")
                        .font(.caption.monospacedDigit())
                    Text(isExtraPersonActive ? "• Extra viewer detected!" : "• Safe")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(isExtraPersonActive ? .red : .green)
                    Spacer()
                }
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 6)
    }
}

private struct StatusBadge: View {
    let isEnabled: Bool
    let intensity: Double
    let isAlert: Bool

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(!isEnabled ? Color.secondary : (isAlert ? Color.red : Color.green))
                .frame(width: 7, height: 7)
            Text(!isEnabled ? "OFF" : (isAlert ? "ALERT • 2+" : "ON • \(Int((intensity * 100).rounded()))%"))
                .font(.caption2.monospacedDigit().weight(.bold))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            !isEnabled ? Color(uiColor: .tertiarySystemFill) : (isAlert ? Color.red.opacity(0.16) : Color.green.opacity(0.15)),
            in: Capsule()
        )
        .foregroundStyle(!isEnabled ? Color.secondary : (isAlert ? Color.red : Color.green))
    }
}

private struct SamplePhoneScreen: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Mock status bar
            HStack {
                Text("9:41")
                    .font(.caption2.weight(.semibold))
                Spacer()
                HStack(spacing: 4) {
                    Image(systemName: "wifi")
                    Image(systemName: "battery.100")
                }
                .font(.caption2)
            }
            .foregroundStyle(.secondary)

            // Mock banking/message card
            HStack(spacing: 10) {
                Circle()
                    .fill(Color.indigo.gradient)
                    .frame(width: 34, height: 34)
                    .overlay(
                        Image(systemName: "lock.fill")
                            .font(.caption)
                            .foregroundStyle(.white)
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text("Private Balance")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("$14,280.50")
                        .font(.title3.weight(.bold).monospacedDigit())
                }
                Spacer()
                Text("Verified")
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.green.opacity(0.18), in: Capsule())
                    .foregroundStyle(.green)
            }
            .padding(10)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))

            // Mock sensitive message lines
            VStack(alignment: .leading, spacing: 6) {
                Text("Messages")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                HStack {
                    Text("Meeting code: 849-201 • Room 4B")
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.blue.opacity(0.16), in: RoundedRectangle(cornerRadius: 10))
                    Spacer()
                }
                HStack {
                    Spacer()
                    Text("Confirmed, see you at 10:30 AM.")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.indigo, in: RoundedRectangle(cornerRadius: 10))
                }
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Color(uiColor: .systemGroupedBackground))
    }
}
