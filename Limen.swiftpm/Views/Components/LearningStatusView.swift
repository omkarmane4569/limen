import SwiftUI

struct LearningStatusView: View {
    let status: LearningStatus
    
    var iconName: String {
        switch status {
        case .insufficient: return "magnifyingglass.circle"
        case .early: return "chart.bar.xaxis"
        case .developing: return "waveform.path.ecg"
        case .established: return "checkmark.seal"
        }
    }
    
    var color: Color {
        switch status {
        case .insufficient: return LimenColors.textSecondary
        case .early: return LimenColors.approaching
        case .developing: return LimenColors.primary
        case .established: return LimenColors.normal
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Learning Status")
                .font(.headline)
                .foregroundColor(LimenColors.textSecondary)
                
            HStack(spacing: LimenSpacing.standard) {
                Image(systemName: iconName)
                    .font(.system(size: 32))
                    .foregroundColor(color)
                    
                VStack(alignment: .leading, spacing: 4) {
                    Text(status.description)
                        .font(.subheadline.weight(.semibold))
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: LimenRadius.standard, style: .continuous).fill(LimenColors.cardBackground))
        }
    }
}
