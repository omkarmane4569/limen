import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Query(sort: \SensorySnapshot.timestamp, order: .forward) private var snapshots: [SensorySnapshot]
    @Query private var profiles: [UserProfile]
    
    @State private var viewModel = DashboardViewModel()
    @State private var showingMonitoringDetail = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: LimenSpacing.section) {
                    
                    monitoringCard
                        .padding(.top, LimenSpacing.standard)
                    
                    if horizontalSizeClass == .regular {
                        HStack(alignment: .top, spacing: LimenSpacing.extraLarge) {
                            RiskHeroView(state: viewModel.thresholdManager.currentState)
                                .frame(maxWidth: .infinity)
                            
                            VStack(spacing: LimenSpacing.extraLarge) {
                                currentEnvironmentSection
                                LearningStatusView(status: viewModel.thresholdManager.learningStatus)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    } else {
                        RiskHeroView(state: viewModel.thresholdManager.currentState)
                        currentEnvironmentSection
                        LearningStatusView(status: viewModel.thresholdManager.learningStatus)
                    }
                    
                    triggerSection
                    
                    HStack(spacing: 6) {
                        Image(systemName: "lock.shield")
                        Text("Processed privately on this device.")
                    }
                    .font(.caption)
                    .foregroundColor(LimenColors.textSecondary)
                    .padding(.bottom, 48)
                    
                }
                .padding(.horizontal, LimenSpacing.large)
                .frame(maxWidth: 1000) 
                .frame(maxWidth: .infinity)
            }
            .navigationTitle(greetingTitle)
            .onChange(of: snapshots) { _, newSnapshots in
                viewModel.updateLearningModel(with: newSnapshots)
            }
            .onAppear {
                viewModel.onAppear()
                viewModel.updateLearningModel(with: snapshots)
            }
            .onDisappear {
                viewModel.onDisappear()
            }
            .limenPageBackground()
            .sheet(isPresented: $showingMonitoringDetail) {
                MonitoringView(viewModel: viewModel)
            }
        }
    }
    
    @ViewBuilder
    private var monitoringCard: some View {
        VStack(spacing: LimenSpacing.standard) {
            HStack {
                Text("MONITORING")
                    .font(.caption.weight(.bold))
                    .foregroundColor(LimenColors.textSecondary)
                Spacer()
                if viewModel.monitoringManager.state == .active {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(LimenColors.normal)
                            .frame(width: 8, height: 8)
                        Text("Active")
                            .font(.caption.weight(.bold))
                            .foregroundColor(LimenColors.normal)
                    }
                } else {
                    Text("Off")
                        .font(.caption)
                        .foregroundColor(LimenColors.textSecondary)
                }
            }
            
            if viewModel.monitoringManager.state == .active {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Sound \(String(format: "%.0f", viewModel.audioMonitor.currentSoundLevel))%")
                        Text("Movement \(String(format: "%.0f", viewModel.motionMonitor.currentMovementLevel))%")
                    }
                    .font(.subheadline)
                    Spacer()
                    Button(action: { showingMonitoringDetail = true }) {
                        Text("View")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(LimenColors.primary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(LimenColors.primary.opacity(0.1))
                            .cornerRadius(LimenRadius.standard)
                    }
                }
            } else {
                HStack {
                    Text("Monitoring is off.")
                        .font(.subheadline)
                        .foregroundColor(LimenColors.textSecondary)
                    Spacer()
                    Button(action: { showingMonitoringDetail = true }) {
                        Text("Start Monitoring")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(LimenColors.primary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(LimenColors.primary.opacity(0.1))
                            .cornerRadius(LimenRadius.standard)
                    }
                }
            }
        }
        .limenCardStyle()
    }
    
    @ViewBuilder
    private var currentEnvironmentSection: some View {
        VStack(alignment: .leading, spacing: LimenSpacing.standard) {
            Text("Current environment")
                .font(.headline)
                .foregroundColor(LimenColors.textSecondary)
            
            HStack(spacing: LimenSpacing.standard) {
                SensorReadoutView(
                    title: "Sound level",
                    value: viewModel.audioMonitor.currentSoundLevel,
                    color: LimenColors.primary,
                    isAvailable: viewModel.audioMonitor.isAuthorized,
                    unavailableMessage: "Unavailable",
                    iconName: "waveform"
                )
                
                SensorReadoutView(
                    title: "Movement level",
                    value: viewModel.motionMonitor.currentMovementLevel,
                    color: LimenColors.normal,
                    isAvailable: viewModel.motionMonitor.isAvailable,
                    unavailableMessage: "Unavailable",
                    iconName: "move.3d"
                )
            }
        }
    }
    
    @ViewBuilder
    private var triggerSection: some View {
        VStack(spacing: LimenSpacing.standard) {
            LimenDestructiveButton(
                title: "I Feel Overwhelmed",
                subtitle: "Capture this moment",
                isSaving: viewModel.saveState == .saving,
                action: recordSnapshot
            )
            .frame(maxWidth: 600)
            
            if viewModel.saveState == .saved {
                Text("Saved — Limen is learning from this moment.")
                    .font(.subheadline)
                    .foregroundColor(LimenColors.textSecondary)
                    .transition(.opacity)
            } else {
                Text("Saved — Limen is learning from this moment.")
                    .font(.subheadline)
                    .foregroundColor(.clear)
                    .accessibilityHidden(true)
            }
        }
    }
    
    private var greetingTitle: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let greeting: String
        switch hour {
        case 0..<12: greeting = "Good morning"
        case 12..<17: greeting = "Good afternoon"
        default: greeting = "Good evening"
        }
        
        if let name = profiles.first?.preferredName, !name.isEmpty {
            return "\(greeting), \(name)"
        }
        return greeting
    }
    
    private func recordSnapshot() {
        Task {
            await viewModel.recordOverwhelmedSnapshot(context: modelContext)
        }
    }
}
