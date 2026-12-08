import SwiftUI

public enum MainAppTab: String, CaseIterable, Identifiable {
    case home
    case history
    case analytics
    case profile

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .home: return "Home"
        case .history: return "Logs"
        case .analytics: return "Stats"
        case .profile: return "Profile"
        }
    }

    public var iconName: String {
        switch self {
        case .home: return "house.fill"
        case .history: return "list.bullet"
        case .analytics: return "chart.bar.fill"
        case .profile: return "person.fill"
        }
    }
}

public struct FloatingTabBar: View {
    @Environment(\.appPalette) private var palette
    @Binding public var currentTab: MainAppTab
    @Binding public var showAddChoiceMenu: Bool

    public init(currentTab: Binding<MainAppTab>, showAddChoiceMenu: Binding<Bool>) {
        self._currentTab = currentTab
        self._showAddChoiceMenu = showAddChoiceMenu
    }

    public var body: some View {
        HStack(spacing: 12) {
            // Frosted Glass Navigation Pill
            HStack {
                ForEach(MainAppTab.allCases) { tab in
                    let isSelected = currentTab == tab
                    Button {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                            currentTab = tab
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: tab.iconName)
                                .font(.system(size: 17, weight: .semibold))
                            if isSelected {
                                Text(tab.title)
                                    .font(.system(size: 12, weight: .bold))
                                    .lineLimit(1)
                            }
                        }
                        .foregroundColor(isSelected ? palette.textPrimary : palette.textSecondary)
                        .padding(.horizontal, isSelected ? 14 : 12)
                        .padding(.vertical, 9)
                        .background(
                            Group {
                                if isSelected {
                                    Capsule()
                                        .fill(palette.isDark ? Color.white.opacity(0.15) : Color.black.opacity(0.09))
                                        .overlay(
                                            Capsule()
                                                .stroke(
                                                    palette.isDark ? Color.white.opacity(0.22) : Color.black.opacity(0.12),
                                                    lineWidth: 0.5
                                                )
                                        )
                                }
                            }
                        )
                    }
                    .buttonStyle(.plain)
                    if tab != MainAppTab.allCases.last {
                        Spacer(minLength: 0)
                    }
                }
            }
            .padding(.horizontal, 10)
            .frame(height: 62)
            .background(
                LinearGradient(
                    colors: palette.isDark
                        ? [Color(hex: "#1E1E22").opacity(0.92), Color(hex: "#141416").opacity(0.96)]
                        : [Color.white.opacity(0.95), Color(hex: "#EBEBE8").opacity(0.90)],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                in: Capsule()
            )
            .overlay(
                Capsule()
                    .stroke(
                        LinearGradient(
                            colors: palette.isDark
                                ? [Color.white.opacity(0.28), Color.white.opacity(0.06)]
                                : [Color.white.opacity(0.8), Color.black.opacity(0.1)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.black.opacity(0.15), radius: 12, x: 0, y: 6)

            // Central/Right Circular + FAB
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    showAddChoiceMenu.toggle()
                }
            } label: {
                ZStack {
                    Circle()
                        .fill(AppThemePalette.primaryAccent.opacity(0.95))
                        .frame(width: 56, height: 56)
                        .overlay(
                            Circle()
                                .stroke(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.35), Color.white.opacity(0.05)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 1
                                )
                        )
                        .shadow(color: Color.black.opacity(0.22), radius: 10, x: 0, y: 5)

                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.white)
                        .rotationEffect(.degrees(showAddChoiceMenu ? 45 : 0))
                }
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }
}
