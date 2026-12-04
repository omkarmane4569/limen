import SwiftUI

struct SnapshotRowView: View {
    let snapshot: SensorySnapshot
    
    // Snapshots signify moments marked explicitly as overwhelming.
    var tintColor: Color { LimenColors.overwhelming }
    var iconName: String { "xmark.octagon.fill" }
    
    var body: some View {
        VStack(spacing: LimenSpacing.standard) {
            HStack(spacing: LimenSpacing.small) {
                Image(systemName: iconName)
                    .foregroundColor(tintColor)
                    .font(.subheadline)
                
                Text("Overwhelming")
                    .font(.headline)
                    .foregroundColor(LimenColors.textPrimary)
                
                Spacer()
                
                Text(snapshot.timestamp, format: .dateTime.hour().minute())
                    .font(.caption)
                    .foregroundColor(LimenColors.textSecondary)
            }
            
            HStack(spacing: LimenSpacing.large) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Sound")
                        .font(.caption)
                        .foregroundColor(LimenColors.textSecondary)
                    Text(String(format: "%.0f%%", snapshot.averageSoundLevel > 0 ? snapshot.averageSoundLevel : snapshot.soundLevel))
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(LimenColors.primary)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Movement")
                        .font(.caption)
                        .foregroundColor(LimenColors.textSecondary)
                    Text(String(format: "%.0f%%", snapshot.averageMovementLevel > 0 ? snapshot.averageMovementLevel : snapshot.movementLevel))
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(LimenColors.normal)
                }
                Spacer()
            }
            
            if snapshot.durationSeconds > 0 {
                HStack {
                    Text("\(String(format: "%.0f", snapshot.durationSeconds))-second context captured")
                        .font(.caption2)
                        .foregroundColor(LimenColors.textSecondary)
                    Spacer()
                }
                .padding(.top, 4)
            }
        }
        .padding(LimenSpacing.standard)
        .background(
            RoundedRectangle(cornerRadius: LimenRadius.standard, style: .continuous)
                .fill(LimenColors.cardBackground)
                .overlay(
                    HStack {
                        Rectangle()
                            .fill(tintColor.opacity(0.3))
                            .frame(width: 4)
                        Spacer()
                    }
                )
                .clipShape(RoundedRectangle(cornerRadius: LimenRadius.standard, style: .continuous))
        )
    }
}
