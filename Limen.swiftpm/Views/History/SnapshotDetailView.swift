import SwiftUI

struct SnapshotDetailView: View {
    let snapshot: SensorySnapshot
    
    var body: some View {
        ScrollView {
            VStack(spacing: LimenSpacing.large) {
                
                VStack(spacing: LimenSpacing.small) {
                    Text("Overwhelming Moment")
                        .font(.title2.weight(.bold))
                    
                    Text(snapshot.timestamp, format: .dateTime.weekday().day().month().year().hour().minute())
                        .font(.headline)
                        .foregroundColor(LimenColors.textSecondary)
                }
                .padding(.top, LimenSpacing.large)
                
                // Adaptive layout: side-by-side on iPad, stacked on iPhone
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: LimenSpacing.standard) {
                        snapshotCards
                    }
                    VStack(spacing: LimenSpacing.standard) {
                        snapshotCards
                    }
                }
                
                VStack(spacing: LimenSpacing.small) {
                    HStack {
                        Text("What happened?")
                            .font(.headline)
                        Spacer()
                    }
                    
                    Text("This snapshot captures the environment around the moment you identified as overwhelming.")
                        .font(.subheadline)
                        .foregroundColor(LimenColors.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        
                    if snapshot.durationSeconds > 0 {
                        HStack(spacing: LimenSpacing.small) {
                            Image(systemName: "clock.arrow.circlepath")
                            Text("\(String(format: "%.0f", snapshot.durationSeconds))-second context")
                        }
                        .font(.caption)
                        .foregroundColor(LimenColors.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 4)
                    }
                }
                .limenCardStyle()
            }
            .padding(.horizontal, LimenSpacing.large)
            .frame(maxWidth: 700) 
            .frame(maxWidth: .infinity)
        }
        .navigationBarTitleDisplayMode(.inline)
    }
    
    @ViewBuilder
    private var snapshotCards: some View {
        VStack(spacing: LimenSpacing.standard) {
            LimenSectionHeader(title: "Sound")
            
            HStack(spacing: LimenSpacing.standard) {
                LimenMetricTile(title: "Average", value: snapshot.averageSoundLevel > 0 ? snapshot.averageSoundLevel : snapshot.soundLevel, color: LimenColors.primary, displayFormat: "%.0f%%")
                LimenMetricTile(title: "Peak", value: snapshot.peakSoundLevel > 0 ? snapshot.peakSoundLevel : snapshot.soundLevel, color: LimenColors.primary, displayFormat: "%.0f%%")
            }
        }
        .limenCardStyle()
        
        VStack(spacing: LimenSpacing.standard) {
            LimenSectionHeader(title: "Movement")
            
            HStack(spacing: LimenSpacing.standard) {
                LimenMetricTile(title: "Average", value: snapshot.averageMovementLevel > 0 ? snapshot.averageMovementLevel : snapshot.movementLevel, color: LimenColors.normal, displayFormat: "%.0f%%")
                LimenMetricTile(title: "Peak", value: snapshot.peakMovementLevel > 0 ? snapshot.peakMovementLevel : snapshot.movementLevel, color: LimenColors.normal, displayFormat: "%.0f%%")
            }
        }
        .limenCardStyle()
    }
}
