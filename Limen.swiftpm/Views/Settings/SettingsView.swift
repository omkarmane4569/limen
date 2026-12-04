import SwiftUI
import SwiftData
import AVFoundation

struct SettingsView: View {
    @State private var micAuthorized = false
    @State private var selection: String?
    
    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                // Remove App settings array and combine into explicit sections for iOS styling
                
                Section(header: Text("Monitoring & Alerts"), footer: Text("Limen can continuously run in the background to notify you proactively.")) {
                    NavigationLink(value: "MonitoringSettings") {
                        Text("Monitoring Settings")
                    }
                }
                
                Section(header: Text("Access")) {
                    HStack {
                        Image(systemName: "mic.fill").foregroundColor(LimenColors.primary)
                        Text("Microphone")
                        Spacer()
                        if !micAuthorized {
                            Button("Open Settings") { openSettings() }.font(.caption)
                        } else {
                            Text("Allowed").foregroundColor(LimenColors.textSecondary)
                        }
                    }
                    HStack {
                        Image(systemName: "move.3d").foregroundColor(LimenColors.normal)
                        Text("Motion Data")
                        Spacer()
                        Text("Available").foregroundColor(LimenColors.textSecondary)
                    }
                }
                
                Section(header: Text("App")) {
                    NavigationLink(value: "PrivacyData") { Text("Privacy & Data") }
                    NavigationLink(value: "About") { Text("About Limen") }
                }
                
                Section(header: Text("Appearance")) {
                    HStack {
                        Text("Appearance")
                        Spacer()
                        Text("System").foregroundColor(LimenColors.textSecondary)
                    }
                    Button("Open Settings") { openSettings() }.font(.caption)
                    Text("Manage Dark Mode, Large Text, and Reduce Motion in your device settings.")
                        .font(.caption)
                        .foregroundColor(LimenColors.textSecondary)
                }
                
            }
            .navigationTitle("Settings")
            .onAppear { micAuthorized = AVAudioApplication.shared.recordPermission == .granted }
        } detail: {
            NavigationStack {
                if let selection = selection {
                    if selection == "PrivacyData" {
                        PrivacyDataView()
                    } else if selection == "About" {
                        AboutView()
                    } else if selection == "MonitoringSettings" {
                        MonitoringSettingsView()
                    }
                } else {
                    Text("Select a setting")
                        .foregroundColor(LimenColors.textSecondary)
                        .navigationTitle("Settings")
                }
            }
        }
    }
    
    private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}

// Ensure the new view sits alongside the others natively
struct MonitoringSettingsView: View {
    @AppStorage("earlyWarningEnabled") private var earlyWarningEnabled = true
    @AppStorage("highRiskAlertEnabled") private var highRiskAlertEnabled = true
    @AppStorage("overwhelmingAlertEnabled") private var overwhelmingAlertEnabled = true
    
    var body: some View {
        Form {
            Section(footer: Text("Limen will attempt to stay active in the background and use local notifications to warn you based on these settings.")) {
                Toggle("Early warning", isOn: $earlyWarningEnabled)
                Toggle("High-risk alert", isOn: $highRiskAlertEnabled)
                Toggle("Overwhelming alert", isOn: $overwhelmingAlertEnabled)
            }
            
            Section(header: Text("Cooldown")) {
                HStack {
                    Text("Notification cooldown")
                    Spacer()
                    Text("10 minutes").foregroundColor(LimenColors.textSecondary)
                }
            }
        }
        .navigationTitle("Monitoring Settings")
    }
}

struct PrivacyDataView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var snapshots: [SensorySnapshot]
    @Query private var profiles: [UserProfile]
    
    @State private var viewModel = DashboardViewModel()
    @State private var showDeleteHistoryAlert = false
    @State private var showDeleteAllAlert = false
    
    @State private var csvURL: URL?
    @State private var showExportErrorAlert = false
    
    var body: some View {
        Form {
            Section(
                header: Text("Your Data"),
                footer: Text("Your Limen data is stored locally on this device.")
            ) {
                HStack { Text("Recorded Moments"); Spacer(); Text("\(snapshots.count)").foregroundColor(LimenColors.textSecondary) }
                HStack { Text("Personal Profile"); Spacer(); Text(profiles.first != nil ? "Configured" : "None").foregroundColor(LimenColors.textSecondary) }
            }
            
            Section(header: Text("Actions"), footer: Text("Export your recorded moments")) {
                if snapshots.isEmpty {
                    Text("Export History to CSV").foregroundColor(LimenColors.textSecondary)
                } else {
                    if let url = csvURL ?? viewModel.generateCSV(from: snapshots) {
                        ShareLink("Export History to CSV", item: url)
                            .onAppear { self.csvURL = url }
                    } else {
                        Button("Export History to CSV") { showExportErrorAlert = true }
                    }
                }
            }
            
            Section(footer: Text("Remove all recorded moments")) {
                Button(action: { showDeleteHistoryAlert = true }) {
                    Text("Delete History").foregroundColor(LimenColors.overwhelming)
                }
            }
            
            Section(footer: Text("Remove your profile, moments and learned data")) {
                Button(action: { showDeleteAllAlert = true }) {
                    Text("Delete All Limen Data").foregroundColor(LimenColors.overwhelming).fontWeight(.bold)
                }
            }
            
            Section {
                NavigationLink(destination: PrivacyPolicyView()) { Text("Privacy Policy") }
            }
        }
        .navigationTitle("Privacy & Data")
        .alert("Export Failed", isPresented: $showExportErrorAlert) { Button("OK", role: .cancel) { } } message: { Text("Limens history could not be prepared for export.") }
        .alert("Delete History?", isPresented: $showDeleteHistoryAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete History", role: .destructive) { viewModel.deleteHistory(context: modelContext, snapshots: snapshots) }
        } message: { Text("This removes all recorded moments and resets your learned pattern.") }
        .alert("Delete All Limen Data?", isPresented: $showDeleteAllAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete All Data", role: .destructive) { viewModel.deleteAllData(context: modelContext, snapshots: snapshots, profiles: profiles) }
        } message: { Text("This permanently removes your local Limen profile and moments.") }
    }
}

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                VStack(spacing: 16) {
                    Image("Logo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 100, height: 100)
                        .clipShape(RoundedRectangle(cornerRadius: LimenRadius.large, style: .continuous))
                    Text("Limen").font(.system(.largeTitle, design: .rounded, weight: .bold))
                    Text("Personal sensory awareness,\ndesigned around your own experience.")
                        .font(.headline).foregroundColor(LimenColors.textSecondary).multilineTextAlignment(.center)
                }
                .padding(.top, 40)
                
                VStack(alignment: .leading, spacing: 24) {
                    Group {
                        Text("How Limen works").font(.headline)
                        Text("Limen monitors your environment's sound and movement in real-time, helping you understand your sensory surroundings.").font(.subheadline).foregroundColor(LimenColors.textSecondary)
                    }
                    Group {
                        Text("Privacy by design").font(.headline)
                        Text("Raw audio is never stored. All processing occurs locally on your device to keep your data private.").font(.subheadline).foregroundColor(LimenColors.textSecondary)
                    }
                    Group {
                        Text("Learning from your experience").font(.headline)
                        Text("When you record an overwhelming moment, Limen learns the sensory parameters to build a personal pattern unique to you.").font(.subheadline).foregroundColor(LimenColors.textSecondary)
                    }
                }
                .padding(.horizontal, 32)
                
                Spacer(minLength: 40)
                
                VStack(spacing: 12) {
                    Text("Version 1.0.0").font(.subheadline).foregroundColor(LimenColors.textSecondary)
                    NavigationLink(destination: PrivacyPolicyView()) { Text("Privacy Policy").font(.subheadline) }
                }
                .padding(.bottom, 40)
                .padding(.horizontal, 32)
            }
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("About Limen")
        .navigationBarTitleDisplayMode(.inline)
    }
}
