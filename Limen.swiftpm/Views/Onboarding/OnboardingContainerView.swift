import SwiftUI
import SwiftData

struct OnboardingContainerView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    
    @Binding var onboardingCompleted: Bool
    @State private var step = 0
    
    @State private var preferredName = ""
    @State private var environmentType: Set<String> = [] 
    @State private var singleEnvironmentRow = ""
    @State private var sensorySensitivityAreas: Set<String> = []
    @State private var selfDescribedSensitivity = ""
    @State private var optionalNotes = ""
    
    var body: some View {
        NavigationStack {
            ZStack {
                LimenColors.background.ignoresSafeArea()
                
                VStack {
                    if step == 0 {
                        WelcomeStep { withAnimation(.spring()) { step = 1 } }
                    } else if step == 1 {
                        WhyLimenStep { withAnimation(.spring()) { step = 2 } }
                    } else if step == 2 {
                        NameStep(preferredName: $preferredName) { withAnimation(.spring()) { step = 3 } }
                    } else if step == 3 {
                        EnvironmentStep(environmentType: $singleEnvironmentRow) { withAnimation(.spring()) { step = 4 } }
                    } else if step == 4 {
                        SituationsStep(sensorySensitivityAreas: $sensorySensitivityAreas) { withAnimation(.spring()) { step = 5 } }
                    } else if step == 5 {
                        SensitivityStep(selfDescribedSensitivity: $selfDescribedSensitivity) { withAnimation(.spring()) { step = 6 } }
                    } else if step == 6 {
                        NotesStep(optionalNotes: $optionalNotes, finishAction: saveAndFinish)
                    }
                }
            }
        }
    }
    
    private func saveAndFinish() {
        let newProfile = UserProfile(
            preferredName: preferredName,
            ageRange: "", 
            environmentType: singleEnvironmentRow,
            sensorySensitivityAreas: Array(sensorySensitivityAreas),
            selfDescribedSensitivity: selfDescribedSensitivity,
            optionalNotes: optionalNotes,
            onboardingCompleted: true
        )
        
        for p in profiles { modelContext.delete(p) }
        modelContext.insert(newProfile)
        try? modelContext.save()
        
        withAnimation(.easeInOut) { onboardingCompleted = true }
    }
}

struct WelcomeStep: View {
    let nextAction: () -> Void
    var body: some View {
        VStack(spacing: LimenSpacing.extraLarge) {
            Spacer()
            Image("Logo")
                .resizable()
                .scaledToFit()
                .frame(width: 100, height: 100)
                .clipShape(RoundedRectangle(cornerRadius: LimenRadius.large, style: .continuous))
                .shadow(color: .black.opacity(0.1), radius: 10, y: 5)
            
            VStack(spacing: LimenSpacing.small) {
                Text("Welcome to Limen").font(.largeTitle.weight(.bold))
                Text("Understand your environment.\nLearn your pattern.")
                    .font(.title3).foregroundColor(LimenColors.textSecondary).multilineTextAlignment(.center)
            }
            Spacer()
            
            Text("Private by design. Your Limen data stays on this device.")
                .font(.footnote).foregroundColor(LimenColors.textSecondary).multilineTextAlignment(.center).padding(.horizontal, LimenSpacing.extraLarge)
            
            LimenPrimaryButton(title: "Get Started", action: nextAction)
                .padding(.horizontal, LimenSpacing.extraLarge)
                .padding(.bottom, LimenSpacing.section)
        }
        .frame(maxWidth: 600)
    }
}

struct WhyLimenStep: View {
    let nextAction: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: LimenSpacing.extraLarge) {
            VStack(alignment: .leading, spacing: LimenSpacing.small) {
                Text("Your privacy,\nyour control.").font(.largeTitle.weight(.bold))
                Text("Sound and movement are processed on your device.").font(.title3).foregroundColor(LimenColors.textSecondary)
            }
            .padding(.top, LimenSpacing.section)
            
            VStack(spacing: LimenSpacing.large) {
                FeatureRow(icon: "waveform", title: "Real-time monitoring", subtitle: "Sound and movement around you")
                FeatureRow(icon: "brain", title: "Learns from your experience", subtitle: "Gets better over time")
                FeatureRow(icon: "lock.shield", title: "Stays on your device", subtitle: "Your data is private and secure")
            }
            .padding(.top, LimenSpacing.standard)
            
            Spacer()
            Text("Limen is a personal sensory-awareness and wellness tool. It is not a medical device and does not diagnose or treat medical conditions.")
                .font(.caption).foregroundColor(LimenColors.textSecondary).multilineTextAlignment(.center)
            
            LimenPrimaryButton(title: "Continue", action: nextAction)
                .padding(.bottom, LimenSpacing.section)
        }
        .padding(.horizontal, LimenSpacing.extraLarge).frame(maxWidth: 600)
    }
}

struct FeatureRow: View {
    let icon: String; let title: String; let subtitle: String
    var body: some View {
        HStack(spacing: LimenSpacing.standard) {
            Image(systemName: icon).font(.title2).foregroundColor(LimenColors.primary).frame(width: 32)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(subtitle).font(.subheadline).foregroundColor(LimenColors.textSecondary)
            }
            Spacer()
        }
    }
}

struct NameStep: View {
    @Binding var preferredName: String
    let nextAction: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: LimenSpacing.large) {
            VStack(alignment: .leading, spacing: LimenSpacing.small) {
                Text("What should Limen call you?").font(.largeTitle.weight(.bold))
                Text("This is optional and stored only on your device.").font(.subheadline).foregroundColor(LimenColors.textSecondary)
            }
            .padding(.top, LimenSpacing.section)
            
            TextField("e.g. Omkar", text: $preferredName)
                .font(.title2)
                .padding()
                .background(RoundedRectangle(cornerRadius: LimenRadius.standard).fill(LimenColors.cardBackground))
            
            Spacer()
            LimenPrimaryButton(title: preferredName.isEmpty ? "Skip" : "Continue", action: nextAction)
                .padding(.bottom, LimenSpacing.section)
        }
        .padding(.horizontal, LimenSpacing.extraLarge).frame(maxWidth: 600)
    }
}

struct EnvironmentStep: View {
    @Binding var environmentType: String
    let nextAction: () -> Void
    
    let options = [
        ("Home", "house"), ("College / School", "graduationcap"),
        ("Office / Work", "briefcase"), ("Outdoors", "leaf"),
        ("Mixed", "square.grid.2x2"), ("Other", "ellipsis.circle")
    ]
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: LimenSpacing.large) {
                VStack(alignment: .leading, spacing: LimenSpacing.small) {
                    Text("Where do you usually use Limen?").font(.largeTitle.weight(.bold))
                    Text("This helps personalize your experience.").font(.subheadline).foregroundColor(LimenColors.textSecondary)
                }
                .padding(.top, LimenSpacing.section)
                
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: LimenSpacing.standard)], spacing: LimenSpacing.standard) {
                    ForEach(options, id: \.0) { option in
                        let isSelected = environmentType == option.0
                        Button(action: { environmentType = option.0 }) {
                            VStack(spacing: LimenSpacing.small) {
                                Image(systemName: option.1).font(.title2)
                                Text(option.0).font(.subheadline.weight(isSelected ? .semibold : .regular))
                            }
                            .foregroundColor(isSelected ? LimenColors.primary : LimenColors.textPrimary)
                            .frame(maxWidth: .infinity, minHeight: 120)
                            .background(isSelected ? LimenColors.primary.opacity(0.1) : LimenColors.cardBackground)
                            .overlay(RoundedRectangle(cornerRadius: LimenRadius.standard).strokeBorder(isSelected ? LimenColors.primary : Color.clear, lineWidth: 2))
                            .cornerRadius(LimenRadius.standard)
                        }
                    }
                }
                
                Spacer(minLength: LimenSpacing.section)
                LimenPrimaryButton(title: "Continue", action: nextAction)
                    .padding(.bottom, LimenSpacing.section)
            }
            .padding(.horizontal, LimenSpacing.extraLarge).frame(maxWidth: 700).frame(maxWidth: .infinity)
        }
    }
}

struct SituationsStep: View {
    @Binding var sensorySensitivityAreas: Set<String>
    let nextAction: () -> Void
    let triggers = ["Loud environments", "Sudden sounds", "Continuous background noise", "Crowded environments", "Lots of movement", "Fast movement around me", "Multiple things happening", "I'm not sure yet"]
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: LimenSpacing.large) {
                VStack(alignment: .leading, spacing: LimenSpacing.small) {
                    Text("What tends to feel overwhelming?").font(.largeTitle.weight(.bold))
                    Text("Select all that apply. Limen uses this only to personalize your experience.").font(.subheadline).foregroundColor(LimenColors.textSecondary)
                }
                .padding(.top, LimenSpacing.section)
                
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: LimenSpacing.small)], spacing: LimenSpacing.small) {
                    ForEach(triggers, id: \.self) { trigger in
                        let isSelected = sensorySensitivityAreas.contains(trigger)
                        Button(action: {
                            if isSelected { sensorySensitivityAreas.remove(trigger) } else {
                                if trigger == "I'm not sure yet" { sensorySensitivityAreas.removeAll() }
                                else { sensorySensitivityAreas.remove("I'm not sure yet") }
                                sensorySensitivityAreas.insert(trigger)
                            }
                        }) {
                            Text(trigger)
                                .font(.subheadline)
                                .foregroundColor(isSelected ? LimenColors.primary : LimenColors.textPrimary)
                                .multilineTextAlignment(.center)
                                .padding(.vertical, 14).padding(.horizontal, 8)
                                .frame(maxWidth: .infinity, minHeight: 80)
                                .background(isSelected ? LimenColors.primary.opacity(0.1) : LimenColors.cardBackground)
                                .overlay(RoundedRectangle(cornerRadius: LimenRadius.standard).strokeBorder(isSelected ? LimenColors.primary : Color.gray.opacity(0.2), lineWidth: 1))
                                .cornerRadius(LimenRadius.standard)
                        }
                    }
                }
                
                Spacer(minLength: LimenSpacing.section)
                LimenPrimaryButton(title: "Continue", action: nextAction)
                    .padding(.bottom, LimenSpacing.section)
            }
            .padding(.horizontal, LimenSpacing.extraLarge).frame(maxWidth: 700).frame(maxWidth: .infinity)
        }
    }
}

struct SensitivityStep: View {
    @Binding var selfDescribedSensitivity: String
    let nextAction: () -> Void
    let levels = ["Still figuring it out", "Occasionally sensitive", "Often sensitive", "Very sensitive", "Prefer not to say"]
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: LimenSpacing.large) {
                VStack(alignment: .leading, spacing: LimenSpacing.small) {
                    Text("How would you describe your sensory sensitivity?").font(.largeTitle.weight(.bold))
                }
                .padding(.top, LimenSpacing.section)
                
                VStack(spacing: LimenSpacing.small) {
                    ForEach(levels, id: \.self) { level in
                        let isSelected = selfDescribedSensitivity == level
                        Button(action: { selfDescribedSensitivity = level }) {
                            HStack {
                                Text(level).font(.body)
                                Spacer()
                                if isSelected { Image(systemName: "checkmark").foregroundColor(LimenColors.primary) }
                            }
                            .foregroundColor(isSelected ? LimenColors.primary : LimenColors.textPrimary)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(isSelected ? LimenColors.primary.opacity(0.1) : LimenColors.cardBackground)
                            .overlay(RoundedRectangle(cornerRadius: LimenRadius.standard).strokeBorder(isSelected ? LimenColors.primary : Color.clear, lineWidth: 1))
                            .cornerRadius(LimenRadius.standard)
                        }
                    }
                }
                
                Spacer(minLength: LimenSpacing.section)
                LimenPrimaryButton(title: "Continue", action: nextAction)
                    .padding(.bottom, LimenSpacing.section)
            }
            .padding(.horizontal, LimenSpacing.extraLarge).frame(maxWidth: 600).frame(maxWidth: .infinity)
        }
    }
}

struct NotesStep: View {
    @Binding var optionalNotes: String
    let finishAction: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: LimenSpacing.large) {
            VStack(alignment: .leading, spacing: LimenSpacing.small) {
                Text("Anything else you'd like Limen to know?").font(.largeTitle.weight(.bold))
            }
            .padding(.top, LimenSpacing.section)
            
            TextEditor(text: $optionalNotes)
                .frame(minHeight: 150, maxHeight: 250)
                .padding(8).background(RoundedRectangle(cornerRadius: LimenRadius.standard).fill(LimenColors.cardBackground))
                .overlay(
                    Group {
                        if optionalNotes.isEmpty {
                            Text("e.g. I find crowded places with loud music difficult...")
                                .foregroundColor(LimenColors.textSecondary)
                                .padding(.horizontal, 12).padding(.vertical, 16).allowsHitTesting(false)
                        }
                    }, alignment: .topLeading
                )
            
            Text("Only add what you're comfortable storing on your device.")
                .font(.caption).foregroundColor(LimenColors.textSecondary)
            
            Spacer()
            LimenPrimaryButton(title: "Finish Setup", action: finishAction)
                .padding(.bottom, LimenSpacing.section)
        }
        .padding(.horizontal, LimenSpacing.extraLarge).frame(maxWidth: 600)
    }
}
