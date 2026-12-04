import SwiftUI
import SwiftData

struct ProfileView: View {
    @Query(sort: \SensorySnapshot.timestamp, order: .forward) private var snapshots: [SensorySnapshot]
    @Query private var profiles: [UserProfile]
    @State private var thresholdManager = ThresholdManager()
    @Environment(\.horizontalSizeClass) private var sizeClass
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: LimenSpacing.extraLarge) {
                    
                    // Header
                    VStack(spacing: LimenSpacing.standard) {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.system(size: 100))
                            .foregroundColor(LimenColors.primary.opacity(0.8))
                        
                        if let name = profiles.first?.preferredName, !name.isEmpty {
                            Text(name)
                                .font(.largeTitle.weight(.bold))
                        }
                        
                        Text("Your Limen profile")
                            .font(.title3)
                            .foregroundColor(LimenColors.textSecondary)
                            
                        Button("Edit") {}
                            .font(.subheadline)
                            .padding(.top, 4)
                            .foregroundColor(LimenColors.primary)
                    }
                    .padding(.top, LimenSpacing.extraLarge)
                    
                    if let profile = profiles.first {
                        if sizeClass == .regular {
                            HStack(alignment: .top, spacing: LimenSpacing.extraLarge) {
                                profileSection(profile: profile)
                                    .frame(maxWidth: .infinity)
                                learningSection
                                    .frame(maxWidth: .infinity)
                            }
                        } else {
                            profileSection(profile: profile)
                            learningSection
                        }
                    } else {
                        Text("No personal profile found.")
                            .foregroundColor(LimenColors.textSecondary)
                    }
                    
                    Spacer(minLength: LimenSpacing.section)
                }
                .padding(.horizontal, LimenSpacing.large)
                .frame(maxWidth: 1000)
                .frame(maxWidth: .infinity)
            }
            .navigationBarHidden(true)
            .limenPageBackground()
            .onAppear {
                thresholdManager.updateThresholds(from: snapshots)
            }
            .onChange(of: snapshots) { _, newSnapshots in
                thresholdManager.updateThresholds(from: newSnapshots)
            }
        }
    }
    
    @ViewBuilder
    private func profileSection(profile: UserProfile) -> some View {
        VStack(alignment: .leading, spacing: LimenSpacing.standard) {
            LimenSectionHeader(title: "Your Profile")
            
            VStack(spacing: 1) {
                if !profile.environmentType.isEmpty {
                    ProfileRow(title: "Environment", value: profile.environmentType)
                }
                
                if !profile.sensorySensitivityAreas.isEmpty {
                    ProfileRow(title: "What affects you", value: profile.sensorySensitivityAreas.joined(separator: " · "))
                }
                
                if !profile.selfDescribedSensitivity.isEmpty {
                    ProfileRow(title: "Sensitivity", value: profile.selfDescribedSensitivity)
                }
                
                if !profile.optionalNotes.isEmpty {
                    ProfileRow(title: "Additional notes", value: profile.optionalNotes)
                }
            }
            .background(LimenColors.cardBackground)
            .cornerRadius(LimenRadius.standard)
        }
    }
    
    @ViewBuilder
    private var learningSection: some View {
        VStack(alignment: .leading, spacing: LimenSpacing.standard) {
            LimenSectionHeader(title: "Your Learning")
            
            VStack(spacing: 1) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Learning status").font(.caption).foregroundColor(LimenColors.textSecondary)
                        Text(thresholdManager.learningStatus.description).font(.body)
                    }
                    Spacer()
                }
                .padding()
                
                Divider().padding(.leading)
                
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Moments recorded").font(.caption).foregroundColor(LimenColors.textSecondary)
                        Text("\(snapshots.count)").font(.body)
                    }
                    Spacer()
                }
                .padding()
                
                if thresholdManager.hasSufficientData {
                    Divider().padding(.leading)
                    
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Learned sound pattern").font(.caption).foregroundColor(LimenColors.textSecondary)
                            Text(String(format: "%.0f%%", thresholdManager.learnedSoundAvgThreshold ?? 0.0)).font(.body)
                        }
                        Spacer()
                    }
                    .padding()
                    
                    Divider().padding(.leading)
                    
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Learned movement pattern").font(.caption).foregroundColor(LimenColors.textSecondary)
                            Text(String(format: "%.0f%%", thresholdManager.learnedMotionAvgThreshold ?? 0.0)).font(.body)
                        }
                        Spacer()
                    }
                    .padding()
                }
            }
            .background(LimenColors.cardBackground)
            .cornerRadius(LimenRadius.standard)
            
            if thresholdManager.hasSufficientData {
                Text("Based on moments you've identified as overwhelming.")
                    .font(.caption)
                    .foregroundColor(LimenColors.textSecondary)
                    .padding(.leading, 8)
            }
        }
    }
}

struct ProfileRow: View {
    let title: String
    let value: String
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundColor(LimenColors.textSecondary)
            Text(value)
                .font(.body)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        Divider().padding(.leading)
    }
}
