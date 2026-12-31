import SwiftUI

enum Palette {
    static let background = Color(red: 0.035, green: 0.065, blue: 0.105)
    static let surface = Color(red: 0.075, green: 0.12, blue: 0.18)
    static let raised = Color(red: 0.10, green: 0.16, blue: 0.23)
    static let accent = Color(red: 0.40, green: 0.93, blue: 0.77)
    static let warning = Color(red: 0.98, green: 0.72, blue: 0.36)
    static let danger = Color(red: 0.98, green: 0.48, blue: 0.48)
    static let secondary = Color(red: 0.68, green: 0.75, blue: 0.83)
}

struct Card<Content: View>: View {
    var title: String?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let title {
                Text(title.uppercased())
                    .font(.caption.weight(.bold))
                    .tracking(1.2)
                    .foregroundStyle(Palette.accent)
            }
            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
