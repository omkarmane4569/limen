// MARK: - Reusable Components

import SwiftUI

struct LimenMetricTile: View {
    let title: String
    let value: Double?
    let color: Color
    let displayFormat: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.subheadline)
                .foregroundColor(LimenColors.textSecondary)
            
            if let val = value {
                Text(String(format: displayFormat, val))
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .foregroundColor(color)
            } else {
                Text("Unavailable")
                    .font(.subheadline)
                    .foregroundColor(LimenColors.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
