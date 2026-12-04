import SwiftUI

struct RiskStateBadge: View {
    let state: ThresholdState
    
    var tintColor: Color {
        switch state {
        case .normal: return .green
        case .approaching: return .yellow
        case .high: return .orange
        case .overwhelming: return .red
        }
    }
    
    var iconName: String {
        switch state {
        case .normal: return "leaf.fill"
        case .approaching: return "circle.dashed" 
        case .high: return "exclamationmark.triangle.fill"
        case .overwhelming: return "xmark.octagon.fill"
        }
    }
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: iconName)
            Text(state.description)
        }
        .font(.caption.weight(.bold))
        .foregroundColor(tintColor)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(tintColor.opacity(0.15))
        .cornerRadius(8)
    }
}
