import SwiftUI
import ExpenseTrackerCore

public struct OnboardingView: View {
    @Environment(\.appPalette) private var palette
    @ObservedObject public var store: ExpenseTrackerStore
    public let onComplete: () -> Void

    @State private var step = 1
    @State private var name = ""
    @State private var budget = "6000"
    @State private var selectedCurrency = "৳"
    @State private var enableBiometrics = false

    public init(store: ExpenseTrackerStore, onComplete: @escaping () -> Void) {
        self.store = store
        self.onComplete = onComplete
    }

    public var body: some View {
        ZStack {
            palette.background.ignoresSafeArea()

            // Ambient backdrop glow
            GeometryReader { geo in
                ZStack {
                    Circle()
                        .fill(Color(hex: "#020203").opacity(palette.isDark ? 0.25 : 0.06))
                        .frame(width: geo.size.width * 0.9)
                        .position(x: geo.size.width * 0.2, y: geo.size.height * 0.15)
                        .blur(radius: 75)

                    Circle()
                        .fill(AppThemePalette.primaryAccent.opacity(0.08))
                        .frame(width: geo.size.width)
                        .position(x: geo.size.width * 0.85, y: geo.size.height * 0.8)
                        .blur(radius: 85)
                }
            }
            .ignoresSafeArea()

            if step <= 3 {
                carouselView
            } else {
                profileSetupView
            }
        }
    }

    private var carouselView: some View {
        VStack(spacing: 0) {
            HStack {
                if step > 1 {
                    Button("Back") {
                        withAnimation(.easeInOut) { step -= 1 }
                    }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(palette.textSecondary)
                } else {
                    Spacer().frame(width: 44)
                }
                Spacer()
                Button("Skip") {
                    withAnimation(.easeInOut) { step = 4 }
                }
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(palette.textSecondary)
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)

            Spacer()

            Group {
                switch step {
                case 1:
                    OnboardingExploreIllustration(palette: palette)
                case 2:
                    OnboardingDiscoveryIllustration(palette: palette)
                default:
                    OnboardingForecastIllustration(palette: palette)
                }
            }
            .frame(width: 260, height: 260)
            .padding(.bottom, 20)

            let title = step == 1 ? "TRACK" : (step == 2 ? "MONITOR" : "FORECAST")
            let desc: String = {
                switch step {
                case 1:
                    return "Log and map where your money goes. Effortlessly organize expenses into categories like Food, Bills, and Transport."
                case 2:
                    return "Track your spending pace in real-time. Receive warning notifications when approaching or exceeding your budget limit."
                default:
                    return "Forecast your month-end savings based on current daily rates. Make smarter financial plans for the future."
                }
            }()

            Text(title)
                .font(.system(size: 32, weight: .black))
                .tracking(-0.5)
                .foregroundColor(palette.textPrimary)
                .padding(.bottom, 10)

            Text(desc)
                .font(.system(size: 15, weight: .medium))
                .lineSpacing(4)
                .foregroundColor(palette.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)

            Spacer()

            HStack {
                if step < 3 {
                    HStack(spacing: 8) {
                        ForEach(1...3, id: \.self) { i in
                            Capsule()
                                .fill(step == i ? palette.textPrimary : palette.textSecondary.opacity(0.4))
                                .frame(width: step == i ? 24 : 8, height: 8)
                                .animation(.spring(response: 0.3), value: step)
                        }
                    }

                    Spacer()

                    Button {
                        withAnimation(.easeInOut) { step += 1 }
                    } label: {
                        Circle()
                            .fill(palette.textPrimary)
                            .frame(width: 56, height: 56)
                            .overlay(
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundColor(palette.background)
                            )
                    }
                    .buttonStyle(.plain)
                } else {
                    Button {
                        withAnimation(.easeInOut) { step = 4 }
                    } label: {
                        Text("START TRACKING YOUR LIFE")
                            .font(.system(size: 15, weight: .bold))
                            .tracking(0.8)
                            .foregroundColor(palette.background)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(palette.textPrimary, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 28)
        }
    }

    private var profileSetupView: some View {
        ScrollView {
            VStack(spacing: 24) {
                HStack {
                    Button("Back") {
                        withAnimation(.easeInOut) { step = 3 }
                    }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(palette.textSecondary)
                    Spacer()
                }

                VStack(spacing: 6) {
                    Text("Welcome to")
                        .font(.system(size: 22, weight: .medium))
                        .foregroundColor(palette.textSecondary)
                    Text("Expense Tracker")
                        .font(.system(size: 36, weight: .bold))
                        .tracking(-1)
                        .foregroundColor(palette.textPrimary)
                    Text("Let's personalize your offline ledger")
                        .font(.system(size: 15))
                        .foregroundColor(palette.textSecondary)
                }
                .padding(.top, 8)

                GlassBox(cornerRadius: 24) {
                    VStack(alignment: .leading, spacing: 18) {
                        Text("Your Profile")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(palette.textPrimary)

                        VStack(alignment: .leading, spacing: 6) {
                            Text("What is your name?")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(palette.textSecondary)
                            HStack(spacing: 10) {
                                Image(systemName: "person.crop.circle")
                                    .foregroundColor(palette.textSecondary)
                                TextField("Your name", text: $name)
                                    .foregroundColor(palette.textPrimary)
                            }
                            .padding(14)
                            .background(palette.background, in: RoundedRectangle(cornerRadius: 12))
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Preferred Currency")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(palette.textSecondary)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(CurrencyFormatterHelper.supportedCurrencies, id: \.symbol) { curr in
                                        let isSelected = selectedCurrency == curr.symbol
                                        Button {
                                            selectedCurrency = curr.symbol
                                        } label: {
                                            Text(curr.name)
                                                .font(.system(size: 12, weight: .bold))
                                                .foregroundColor(isSelected ? .white : palette.textPrimary)
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 8)
                                                .background(
                                                    isSelected ? AppThemePalette.primaryAccent : palette.background,
                                                    in: RoundedRectangle(cornerRadius: 10)
                                                )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Monthly Budget Limit (\(selectedCurrency))")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(palette.textSecondary)
                            HStack(spacing: 10) {
                                Image(systemName: "wallet.pass")
                                    .foregroundColor(palette.textSecondary)
                                TextField("6000", text: $budget)
                                    .keyboardType(.decimalPad)
                                    .foregroundColor(palette.textPrimary)
                            }
                            .padding(14)
                            .background(palette.background, in: RoundedRectangle(cornerRadius: 12))
                        }

                        HStack(spacing: 12) {
                            Image(systemName: BiometricService.biometrySystemImage())
                                .font(.system(size: 20))
                                .foregroundColor(AppThemePalette.primaryAccent)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Enable \(BiometricService.biometryLabel()) Lock")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(palette.textPrimary)
                                Text("Protect your offline financial data")
                                    .font(.system(size: 12))
                                    .foregroundColor(palette.textSecondary)
                            }
                            Spacer()
                            Toggle("", isOn: $enableBiometrics)
                                .labelsHidden()
                                .tint(AppThemePalette.primaryAccent)
                        }
                    }
                    .padding(24)
                }

                Button {
                    let parsedBudget = Double(budget) ?? 6000.0
                    store.completeOnboarding(
                        name: name,
                        budget: parsedBudget,
                        enableBiometrics: enableBiometrics,
                        currency: selectedCurrency
                    )
                    NotificationService.requestPermissionAndScheduleReminders()
                    onComplete()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Get Started")
                            .font(.system(size: 16, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(AppThemePalette.primaryAccent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(24)
        }
    }
}

// MARK: - Animated Onboarding Illustrations

private struct OnboardingExploreIllustration: View {
    let palette: AppThemePalette
    @State private var floatUp = false

    var body: some View {
        ZStack {
            Ellipse()
                .fill(Color.gray.opacity(0.25))
                .frame(width: 150, height: 26)
                .offset(y: 78)

            // Portal frame
            RoundedRectangle(cornerRadius: 18)
                .stroke(palette.textPrimary, lineWidth: 10)
                .frame(width: 100, height: 140)
                .offset(y: 6)

            RoundedRectangle(cornerRadius: 12)
                .fill(AppThemePalette.primaryAccent)
                .frame(width: 72, height: 120)
                .offset(y: 12)

            Ellipse()
                .fill(palette.isDark ? Color(hex: "#1E1E22") : Color(hex: "#0C0C0C"))
                .frame(width: 42, height: 74)
                .offset(y: 14)

            Circle()
                .fill(AppThemePalette.primaryAccent)
                .frame(width: 34, height: 34)
                .offset(x: 72, y: floatUp ? -95 : -78)
                .animation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true), value: floatUp)
        }
        .onAppear { floatUp = true }
    }
}

private struct OnboardingDiscoveryIllustration: View {
    let palette: AppThemePalette
    @State private var spin = false

    var body: some View {
        ZStack {
            Ellipse()
                .fill(Color.gray.opacity(0.25))
                .frame(width: 165, height: 26)
                .offset(y: 80)

            RoundedRectangle(cornerRadius: 16)
                .fill(palette.textPrimary)
                .frame(width: 130, height: 24)
                .offset(y: 60)

            RoundedRectangle(cornerRadius: 20)
                .fill(AppThemePalette.primaryAccent)
                .frame(width: 76, height: 76)
                .rotationEffect(.degrees(45))
                .offset(y: 8)

            RoundedRectangle(cornerRadius: 8)
                .fill(AppThemePalette.primaryAccent)
                .frame(width: 30, height: 30)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(palette.textPrimary, lineWidth: 3)
                )
                .rotationEffect(.degrees(spin ? 360 : 0))
                .offset(y: -78)
                .animation(.linear(duration: 4.5).repeatForever(autoreverses: false), value: spin)
        }
        .onAppear { spin = true }
    }
}

private struct OnboardingForecastIllustration: View {
    let palette: AppThemePalette
    @State private var pulse = false

    var body: some View {
        ZStack {
            Ellipse()
                .fill(Color.gray.opacity(0.25))
                .frame(width: 155, height: 24)
                .offset(y: 80)

            VStack(spacing: 12) {
                HStack(alignment: .bottom, spacing: 14) {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(palette.textPrimary)
                        .frame(width: 26, height: pulse ? 68 : 48)
                    RoundedRectangle(cornerRadius: 10)
                        .fill(AppThemePalette.primaryAccent)
                        .frame(width: 26, height: pulse ? 105 : 85)
                    RoundedRectangle(cornerRadius: 10)
                        .fill(palette.textPrimary)
                        .frame(width: 26, height: pulse ? 132 : 112)
                }
                .animation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true), value: pulse)

                RoundedRectangle(cornerRadius: 6)
                    .fill(palette.textPrimary)
                    .frame(width: 120, height: 10)
            }
        }
        .onAppear { pulse = true }
    }
}
