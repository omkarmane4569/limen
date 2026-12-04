import SwiftUI

struct RiskHeroView: View {
    let state: ThresholdState
    
    var iconName: String {
        switch state {
        case .normal: return "leaf.fill"
        case .approaching: return "circle.dashed" 
        case .high: return "exclamationmark.triangle.fill"
        case .overwhelming: return "xmark.octagon.fill"
        }
    }
    
    var tintColor: Color {
        switch state {
        case .normal: return LimenColors.normal
        case .approaching: return LimenColors.approaching
        case .high: return LimenColors.highRisk
        case .overwhelming: return LimenColors.overwhelming
        }
    }
    
    var supportingText: String {
        switch state {
        case .normal:
            return "Your current environment seems comfortable."
        case .approaching:
            return "Your environment is getting more intense."
        case .high:
            return "Your environment is approaching your learned pattern."
        case .overwhelming:
            return "This moment is above your learned pattern."
        }
    }
    
    var body: some View {
        VStack(spacing: LimenSpacing.large) {
            Image(systemName: iconName)
                .font(.system(size: 50))
                .foregroundColor(tintColor)
                
            Text(state.description)
                .font(.system(.title, design: .rounded, weight: .bold))
                .foregroundColor(LimenColors.textPrimary)
                .multilineTextAlignment(.center)
            
            Text(supportingText)
                .font(.body)
                .foregroundColor(LimenColors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .padding(.vertical, LimenSpacing.section)
        .padding(.horizontal, LimenSpacing.large)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: LimenRadius.large, style: .continuous)
                .fill(LimenColors.cardBackground)
                .shadow(color: tintColor.opacity(0.1), radius: 20, y: 10)
        )
        .overlay(
            RoundedRectangle(cornerRadius: LimenRadius.large, style: .continuous)
                .strokeBorder(tintColor.opacity(0.2), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Current Risk State: \(state.description). \(supportingText)")
    }
}
