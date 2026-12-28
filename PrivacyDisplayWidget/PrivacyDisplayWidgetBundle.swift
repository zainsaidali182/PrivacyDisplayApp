import SwiftUI
import WidgetKit

@main
struct PrivacyDisplayWidgetBundle: WidgetBundle {
    var body: some Widget {
        PrivacyDisplayControl()
        PrivacyDisplayStatusWidget()
    }
}
