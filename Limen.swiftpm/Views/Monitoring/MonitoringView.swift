import SwiftUI
import AVFoundation

struct MonitoringView: View {
    @Bindable var viewModel: DashboardViewModel
    @Environment(\.dismiss) private var dismiss
    
    @AppStorage("hasCompletedMonitoringSetup") private var hasCompletedSetup = false
    @State private var showingSettingsAlert = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: LimenSpacing.section) {
                    
                    if !hasCompletedSetup {
                        setupStateView
                    } else if viewModel.monitoringManager.state == .active {
                        activeStateView
                    } else {
                        inactiveStateView
                    }
                    
                    if hasCompletedSetup {
                        Text("Limen evaluates your environment against your learned sensory pattern and will notify you when conditions are elevated.\nLimen can continue monitoring while you're using other apps or when your device is locked. Force-quitting Limen stops continuous monitoring.")
                            .font(.footnote)
                            .foregroundColor(LimenColors.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, LimenSpacing.extraLarge)
                    }
                }
                .padding(.horizontal, LimenSpacing.large)
                .padding(.vertical, LimenSpacing.large)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle("Continuous Monitoring")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .limenPageBackground()
            .alert("Microphone Access Required", isPresented: $showingSettingsAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            } message: {
                Text("Limen needs microphone access to measure sound activity in the background. Raw audio is never recorded.")
            }
        }
    }
    
    @ViewBuilder
    private var setupStateView: some View {
        VStack(alignment: .leading, spacing: LimenSpacing.extraLarge) {
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Enable Smart Alerts")
                    .font(.title2.weight(.bold))
                Text("Limen can monitor your environment in the background and notify you proactively.")
                    .font(.body)
                    .foregroundColor(LimenColors.textSecondary)
            }
            
            VStack(alignment: .leading, spacing: LimenSpacing.large) {
                permissionRow(
                    icon: "mic.fill",
                    color: LimenColors.primary,
                    title: "Microphone",
                    description: "Used to measure sound activity. Limen does not record or store raw audio."
                )
                
                permissionRow(
                    icon: "move.3d",
                    color: LimenColors.normal,
                    title: "Motion",
                    description: "Used to measure movement activity."
                )
                
                permissionRow(
                    icon: "bell.badge.fill",
                    color: .red,
                    title: "Notifications",
                    description: "Used to alert you when your environment approaches your learned pattern."
                )
            }
            .padding(.vertical, LimenSpacing.standard)
            
            LimenPrimaryButton(title: "Continue") {
                Task {
                    await requestPermissionsFlow()
                }
            }
        }
    }
    
    @ViewBuilder
    private func permissionRow(icon: String, color: Color, title: String, description: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
                .frame(width: 32)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(description)
                    .font(.subheadline)
                    .foregroundColor(LimenColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
    
    @ViewBuilder
    private var activeStateView: some View {
        VStack(spacing: LimenSpacing.section) {
            HStack {
                Circle()
                    .fill(LimenColors.normal)
                    .frame(width: 10, height: 10)
                    .modifier(PulseEffect())
                Text("Monitoring Active")
                    .font(.headline)
            }
            
            VStack(spacing: LimenSpacing.large) {
                LimenSectionHeader(title: "Current Environment")
                
                HStack(spacing: LimenSpacing.standard) {
                    SensorReadoutView(
                        title: "Sound",
                        value: viewModel.audioMonitor.currentSoundLevel,
                        color: LimenColors.primary,
                        isAvailable: viewModel.audioMonitor.isAuthorized,
                        unavailableMessage: "N/A",
                        iconName: "waveform"
                    )
                    
                    SensorReadoutView(
                        title: "Movement",
                        value: viewModel.motionMonitor.currentMovementLevel,
                        color: LimenColors.normal,
                        isAvailable: viewModel.motionMonitor.isAvailable,
                        unavailableMessage: "N/A",
                        iconName: "move.3d"
                    )
                }
            }
            
            VStack(spacing: LimenSpacing.large) {
                LimenSectionHeader(title: "Risk")
                RiskHeroView(state: viewModel.thresholdManager.currentState)
            }
            
            VStack(spacing: LimenSpacing.small) {
                Text("Monitoring for")
                    .font(.caption)
                    .foregroundColor(LimenColors.textSecondary)
                Text(viewModel.monitoringManager.timeRunningString)
                    .font(.system(.title, design: .rounded, weight: .semibold))
            }
            
            Button(action: {
                withAnimation { viewModel.monitoringManager.stopMonitoring() }
            }) {
                Text("Stop Monitoring")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(LimenColors.textSecondary)
                    .cornerRadius(LimenRadius.standard)
            }
        }
    }
    
    @ViewBuilder
    private var inactiveStateView: some View {
        VStack(spacing: LimenSpacing.section) {
            VStack(spacing: LimenSpacing.standard) {
                Image(systemName: "bell.slash")
                    .font(.system(size: 60))
                    .foregroundColor(LimenColors.textSecondary)
                    
                Text("Monitoring is currently off.")
                    .font(.title2.weight(.bold))
                    
                Text("Start a session for continuous background evaluation and smart alerts.")
                    .font(.body)
                    .foregroundColor(LimenColors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            
            LimenPrimaryButton(title: "Start Monitoring") {
                checkAndStartMonitoring()
            }
        }
        .padding(.vertical, LimenSpacing.section)
    }
    
    private func checkAndStartMonitoring() {
        let status = AVAudioApplication.shared.recordPermission
        if status == .denied {
            showingSettingsAlert = true
        } else if status == .undetermined {
            Task { await requestPermissionsFlow() }
        } else {
            withAnimation { viewModel.monitoringManager.startMonitoring() }
        }
    }
    
    private func requestPermissionsFlow() async {
        // 1. Microphone
        if AVAudioApplication.shared.recordPermission == .undetermined {
            _ = await AVAudioApplication.requestRecordPermission()
        }
        
        // 2. Notifications
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        if settings.authorizationStatus == .notDetermined {
            _ = try? await center.requestAuthorization(options: [.alert, .sound])
        }
        
        // CoreMotion permission will natively trigger when motionMonitor activates inside dashboard
        
        await MainActor.run {
            withAnimation {
                hasCompletedSetup = true
                if AVAudioApplication.shared.recordPermission == .granted {
                    viewModel.monitoringManager.startMonitoring()
                } else {
                    showingSettingsAlert = true
                }
            }
        }
    }
}

private struct PulseEffect: ViewModifier {
    @State private var pulse = false
    func body(content: Content) -> some View {
        content
            .scaleEffect(pulse ? 1.2 : 1.0)
            .opacity(pulse ? 0.7 : 1.0)
            .onAppear {
                withAnimation(Animation.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                    pulse = true
                }
            }
    }
}
