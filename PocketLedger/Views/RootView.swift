import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: LedgerStore
    @State private var tab: Int = 0
    @State private var showingEditor = false

    private let tabs: [(title: String, symbol: String)] = [
        ("总览", "square.grid.2x2.fill"),
        ("明细", "list.bullet"),
        ("我的", "person.crop.circle")
    ]

    var body: some View {
        ZStack {
            AmbientBackdrop()

            Group {
                switch tab {
                case 0: OverviewView()
                case 1: LedgerListView()
                default: ProfileView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.opacity)

            VStack(spacing: 10) {
                Spacer()
                PrimaryGlassButton(title: "记一笔", symbol: "plus") {
                    showingEditor = true
                }
                .padding(.horizontal, 18)

                LiquidTabBar(selection: $tab, items: tabs)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 6)
            }
            .animation(Motion.fade, value: tab)
        }
        .fullScreenCover(isPresented: $showingEditor) {
            EntryEditorView(entry: nil, presetKind: .expense)
        }
    }
}
