import SwiftUI

struct PrivacyPolicyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: LimenSpacing.extraLarge) {
                
                VStack(alignment: .leading, spacing: LimenSpacing.small) {
                    Text("Privacy Policy")
                        .font(.largeTitle.weight(.bold))
                    Text("Your data stays under your control.")
                        .font(.title3)
                        .foregroundColor(LimenColors.textSecondary)
                }
                .padding(.top, LimenSpacing.section)
                
                Group {
                    PolicySection(
                        title: "What Limen Collects",
                        bodyText: "Limen processes numerical indicators of your device's physical environment, specifically overall sound levels and movement intensity. The application does not store information that can identify you personally, and it does not listen to conversational speech."
                    )
                    
                    PolicySection(
                        title: "Audio Privacy & Continuous Monitoring",
                        bodyText: "Limen is designed around acoustic privacy. When active, or when a background monitoring session is explicitly enabled, the microphone is solely used to calculate a running average of volume intensity. Raw audio is never recorded, never transmitted, and never saved.\n\nLimen can continue monitoring while you're using other apps or when your device is locked. Force-quitting Limen stops continuous monitoring."
                    )
                    
                    PolicySection(
                        title: "Motion Data",
                        bodyText: "The application accesses your device’s motion coprocessor to estimate the level of physical movement. This data is converted into a generic numeric intensity percentage and merged into your environmental profile."
                    )
                    
                    PolicySection(
                        title: "Personal Profile",
                        bodyText: "Any voluntary metadata provided during onboarding—such as typical environments, sensory sensitivities, and optional notes—is logged strictly on your physical device. It is never transmitted."
                    )
                }
                
                Group {
                    PolicySection(
                        title: "How Your Data Is Used",
                        bodyText: "Limen uses your historical saved moments to construct a local statistical baseline representing your typical overwhelming sensory thresholds. If you enable continuous monitoring, Limen evaluates live data against this baseline dynamically to offer local early-warning notifications."
                    )
                    
                    PolicySection(
                        title: "Where Your Data Is Stored",
                        bodyText: "Everything remains encrypted on your device. Limen does not utilize web servers, external crash reporters, analytics trackers, or cloud databases."
                    )
                    
                    PolicySection(
                        title: "Sharing",
                        bodyText: "Limen will never automatically share your data. You may explicitly choose to export your historical snapshot data as a CSV file to share with practitioners using the native system export capabilities."
                    )
                }
                
                Group {
                    PolicySection(
                        title: "Deletion",
                        bodyText: "You retain full jurisdiction over your data. In the Settings tab, you can permanently delete your entire history or completely wipe your personal profile."
                    )
                    
                    PolicySection(
                        title: "Medical Disclaimer",
                        bodyText: "Limen is an assistive sensory-awareness utility, not a medical or diagnostic tool. Alert notifications and historical patterns reflect mathematical correlations, not medical diagnoses."
                    )
                }
                
            }
            .padding(.horizontal, LimenSpacing.extraLarge)
            .frame(maxWidth: 700) 
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, LimenSpacing.section)
        }
        .navigationBarTitleDisplayMode(.inline)
        .limenPageBackground()
    }
}

private struct PolicySection: View {
    let title: String
    let bodyText: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            Text(bodyText)
                .font(.body)
                .foregroundColor(LimenColors.textSecondary)
                .lineSpacing(4)
        }
    }
}
