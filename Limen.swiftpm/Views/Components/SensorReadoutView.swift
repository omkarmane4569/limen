import SwiftUI

struct SensorReadoutView: View {
    let title: String
    let value: Double
    let color: Color
    let isAvailable: Bool
    let unavailableMessage: String
    let iconName: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Image(systemName: iconName)
                    .foregroundColor(color)
                Text(title)
                    .font(.caption)
                    .foregroundColor(LimenColors.textSecondary)
            }
            
            if isAvailable {
                Text(String(format: "%.0f%%", value))
                    .font(.system(.title2, design: .rounded, weight: .semibold))
                    .foregroundColor(color)
                
                HStack(spacing: 2) {
                    ForEach(0..<5) { i in
                        let threshold = Double(i) * 20.0
                        RoundedRectangle(cornerRadius: 1)
                            .fill(value >= threshold ? color : color.opacity(0.1))
                            .frame(height: 4)
                    }
                }
                .padding(.top, 4)
            } else {
                Text(unavailableMessage)
                    .font(.system(.headline, design: .rounded, weight: .bold))
                    .foregroundColor(LimenColors.textSecondary)
                    .padding(.vertical, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .limenCardStyle()
    }
}
