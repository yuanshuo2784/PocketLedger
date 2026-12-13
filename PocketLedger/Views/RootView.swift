import SwiftUI

struct RootView: View {
    @State private var tab: Int = 0
    @State private var showingAdd = false

    var body: some View {
        ZStack {
            AmbientBackground()

            Group {
                switch tab {
                case 0: OverviewView()
                case 1: LedgerListView()
                case 2: StatsView()
                default: SettingsView2()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(.easeInOut(duration: 0.22), value: tab)

            VStack {
                Spacer()
                bottomBar
            }
            .ignoresSafeArea(.keyboard, edges: .bottom)
        }
        .sheet(isPresented: $showingAdd) {
            EntryEditorView(entry: nil, presetKind: .expense)
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 6) {
            tabButton(index: 0, title: "总览", symbol: "square.grid.2x2.fill")
            tabButton(index: 1, title: "明细", symbol: "list.bullet.rectangle.fill")

            Button {
                SoftHaptics.tap()
                showingAdd = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background {
                        Circle()
                            .fill(
                                LinearGradient(colors: [Theme.accent, Theme.transfer],
                                               startPoint: .topLeading, endPoint: .bottomTrailing)
                            )
                    }
                    .overlay {
                        Circle().strokeBorder(Color.white.opacity(0.35), lineWidth: 1)
                    }
                    .shadow(color: Theme.accent.opacity(0.55), radius: 16, y: 8)
            }
            .offset(y: -6)

            tabButton(index: 2, title: "统计", symbol: "chart.pie.fill")
            tabButton(index: 3, title: "我的", symbol: "person.crop.circle.fill")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .liquidGlass(RoundedRectangle(cornerRadius: 30, style: .continuous), intensity: 0.6)
        .padding(.horizontal, 18)
        .padding(.bottom, 4)
    }

    private func tabButton(index: Int, title: String, symbol: String) -> some View {
        Button {
            SoftHaptics.tap()
            withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
                tab = index
            }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .semibold))
                Text(title)
                    .font(.system(size: 10, weight: .medium))
            }
            .foregroundStyle(tab == index ? Theme.accent : Theme.tertiaryText)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }
    }
}
