import SwiftUI

// MARK: - Colors
struct LimenColors {
    static let primary = Color.blue
    static let normal = Color.green
    static let approaching = Color.orange
    static let highRisk = Color.orange // Or a custom orange/red mix if desired, but Apple standard is orange
    static let overwhelming = Color.red
    
    static let background = Color(UIColor.systemGroupedBackground)
    static let cardBackground = Color(UIColor.secondarySystemGroupedBackground)
    static let textPrimary = Color.primary
    static let textSecondary = Color.secondary
}

// MARK: - Spacing
struct LimenSpacing {
    static let small: CGFloat = 8
    static let standard: CGFloat = 16
    static let large: CGFloat = 24
    static let extraLarge: CGFloat = 32
    static let section: CGFloat = 40
}

// MARK: - Corner Radius
struct LimenRadius {
    static let small: CGFloat = 12
    static let standard: CGFloat = 16
    static let large: CGFloat = 24
}

// MARK: - View Modifiers
struct LimenCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(LimenSpacing.standard)
            .background(
                RoundedRectangle(cornerRadius: LimenRadius.standard, style: .continuous)
                    .fill(LimenColors.cardBackground)
            )
    }
}

extension View {
    func limenCardStyle() -> some View {
        self.modifier(LimenCardModifier())
    }
}

struct LimenPageBackgroundModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(LimenColors.background.ignoresSafeArea())
    }
}

extension View {
    func limenPageBackground() -> some View {
        self.modifier(LimenPageBackgroundModifier())
    }
}

// MARK: - Reusable Components

struct LimenSectionHeader: View {
    let title: String
    var body: some View {
        Text(title.uppercased())
            .font(.caption.weight(.semibold))
            .foregroundColor(LimenColors.textSecondary)
            .padding(.leading, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct LimenPrimaryButton: View {
    let title: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(LimenColors.primary)
                .cornerRadius(LimenRadius.standard)
        }
    }
}

struct LimenDestructiveButton: View {
    let title: String
    let subtitle: String?
    let isSaving: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Text(isSaving ? "Saving moment..." : title)
                    .font(.title2.weight(.bold))
                
                if !isSaving, let sub = subtitle {
                    Text(sub)
                        .font(.subheadline)
                        .opacity(0.9)
                } else if isSaving {
                    ProgressView().progressViewStyle(CircularProgressViewStyle(tint: .white))
                }
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .background(isSaving ? LimenColors.overwhelming.opacity(0.5) : LimenColors.overwhelming)
            .cornerRadius(LimenRadius.large)
        }
        .disabled(isSaving)
    }
}

struct LimenMetricCard: View {
    let title: String
    let value: Double? // nil means unavailable
    let color: Color
    let iconName: String?
    let displayFormat: String // e.g. "%.0f%%"
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                if let icon = iconName {
                    Image(systemName: icon)
                        .foregroundColor(color)
                }
                Text(title)
                    .font(.caption)
                    .foregroundColor(LimenColors.textSecondary)
            }
            
            if let val = value {
                Text(String(format: displayFormat, val))
                    .font(.system(.title2, design: .rounded, weight: .semibold))
                    .foregroundColor(color)
            } else {
                Text("Unavailable")
                    .font(.system(.headline, design: .rounded, weight: .bold))
                    .foregroundColor(LimenColors.textSecondary)
                    .padding(.vertical, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .limenCardStyle()
    }
}
