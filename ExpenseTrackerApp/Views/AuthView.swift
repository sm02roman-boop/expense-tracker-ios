import SwiftUI

public struct AuthView: View {
    @Environment(\.appPalette) private var palette
    public let onAuthenticated: @MainActor () -> Void

    @State private var errorMessage = ""
    @State private var canAuth = true

    public init(onAuthenticated: @escaping @MainActor () -> Void) {
        self.onAuthenticated = onAuthenticated
    }

    public var body: some View {
        ZStack {
            palette.background.ignoresSafeArea()

            GeometryReader { geo in
                ZStack {
                    Circle()
                        .fill(Color(hex: "#020203").opacity(palette.isDark ? 0.25 : 0.08))
                        .frame(width: geo.size.width * 0.9)
                        .position(x: geo.size.width * 0.2, y: geo.size.height * 0.1)
                        .blur(radius: 80)

                    Circle()
                        .fill(AppThemePalette.primaryAccent.opacity(0.08))
                        .frame(width: geo.size.width)
                        .position(x: geo.size.width * 0.85, y: geo.size.height * 0.85)
                        .blur(radius: 85)
                }
            }
            .ignoresSafeArea()

            GlassBox(cornerRadius: 24) {
                VStack(spacing: 22) {
                    GlassBox(cornerRadius: 40) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundColor(AppThemePalette.primaryAccent)
                            .frame(width: 80, height: 80)
                    }

                    VStack(spacing: 8) {
                        Text("Authentication Required")
                            .font(.system(size: 22, weight: .bold))
                            .tracking(-0.5)
                            .foregroundColor(palette.textPrimary)

                        Text(errorMessage.isEmpty ? "Please verify with \(BiometricService.biometryLabel()) to open your ledger" : errorMessage)
                            .font(.system(size: 14))
                            .foregroundColor(errorMessage.isEmpty ? palette.textSecondary : AppThemePalette.primaryAccent)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 12)
                    }

                    if canAuth {
                        Button {
                            triggerAuth()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: BiometricService.biometrySystemImage())
                                    .font(.system(size: 18, weight: .semibold))
                                Text("Unlock with \(BiometricService.biometryLabel())")
                                    .font(.system(size: 16, weight: .bold))
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 54)
                            .background(AppThemePalette.primaryAccent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button {
                            onAuthenticated()
                        } label: {
                            Text("Proceed to App")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 54)
                                .background(AppThemePalette.primaryAccent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(28)
            }
            .padding(.horizontal, 28)
        }
        .onAppear {
            triggerAuth()
        }
    }

    private func triggerAuth() {
        guard BiometricService.canAuthenticate() else {
            canAuth = false
            errorMessage = "Device passcode or biometrics not set up."
            return
        }
        BiometricService.authenticate { success, err in
            Task { @MainActor in
                if success {
                    onAuthenticated()
                } else if let err {
                    errorMessage = err
                }
            }
        }
    }
}
