import AppKit
import CoreModel
import SwiftUI

// MARK: - 设置窗口顶部实时菜单栏预览条（对照文章配图 5/6）

struct MenuBarPreviewBar: View {
    let store: MetricsStore
    @State private var previewDark = false

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 12) {
                HStack(spacing: 6) {
                    Image(systemName: "apple.logo")
                    Text("Finder").fontWeight(.semibold)
                }
                .font(.system(size: 13))

                Spacer()

                ForEach(store.config.instances.filter(\.enabled)) { inst in
                    InstancePreviewRepresentable(
                        instance: inst,
                        store: store,
                        appearance: NSAppearance(named: previewDark ? .darkAqua : .aqua)
                    )
                    .frame(height: 22)
                }

                if store.config.showTrioIcon {
                    let sz = MenuBarImageRenderer.trioSize(for: store.config.menuBarStyle)
                    TrioPreviewRepresentable(
                        state: MenuBarRenderHelper.trioState(from: store),
                        appearance: NSAppearance(named: previewDark ? .darkAqua : .aqua)
                    )
                    .frame(width: sz.width, height: sz.height)
                }

                Text("9:41")
                    .font(.system(size: 12, weight: .medium))
                    .monospacedDigit()

                Button {
                    previewDark.toggle()
                } label: {
                    Label(previewDark ? "深色" : "浅色", systemImage: previewDark ? "moon.fill" : "sun.max.fill")
                        .font(.system(size: 11, weight: .medium))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(.primary.opacity(0.1), in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .foregroundStyle(previewDark ? .white : .black)
            .padding(.horizontal, 14)
            .frame(height: 34)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(previewDark ? Color(white: 0.14) : Color(white: 0.94))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(.primary.opacity(0.12), lineWidth: 0.75)
            )
            .shadow(color: .black.opacity(0.08), radius: 6, y: 2)

            Text("实时预览 · 调节下方各项参数即刻在上方呈现")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 6)
    }
}

struct TrioPreviewRepresentable: NSViewRepresentable {
    let state: TrioIconNSView.State
    let appearance: NSAppearance?

    func makeNSView(context: Context) -> TrioIconNSView {
        let v = TrioIconNSView()
        v.state = state
        v.forcedAppearance = appearance
        return v
    }

    func updateNSView(_ nsView: TrioIconNSView, context: Context) {
        nsView.state = state
        nsView.forcedAppearance = appearance
    }
}

private struct InstancePreviewRepresentable: NSViewRepresentable {
    let instance: MenuBarInstance
    let store: MetricsStore
    let appearance: NSAppearance?

    func makeNSView(context: Context) -> InstanceNSView {
        let v = InstanceNSView()
        apply(to: v)
        return v
    }

    func updateNSView(_ nsView: InstanceNSView, context: Context) {
        apply(to: nsView)
    }

    private func apply(to v: InstanceNSView) {
        v.layout = instance.layout
        v.topPieces = MenuBarRenderHelper.pieces(from: instance.topRow, store: store)
        v.bottomPieces = MenuBarRenderHelper.pieces(from: instance.bottomRow, store: store)
        v.forcedAppearance = appearance
    }
}
