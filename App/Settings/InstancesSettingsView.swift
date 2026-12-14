import AppKit
import CoreModel
import SwiftUI
import UniformTypeIdentifiers

// MARK: - 菜单栏布局与实例编辑器（对照文章配图 5）

struct InstancesSettingsView: View {
    @Bindable var store: MetricsStore
    @State private var selectedID: UUID?
    @State private var editingTargetRow: RowTarget = .top
    @State private var importError: String?

    enum RowTarget { case top, bottom }

    var body: some View {
        HStack(spacing: 0) {
            instanceListPane
                .frame(width: 245)

            Divider()

            if let idx = selectedIndex {
                instanceEditorPane(index: idx)
            } else {
                ContentUnavailableView("选择一个菜单栏实例", systemImage: "menubar.rectangle")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear {
            if selectedID == nil { selectedID = store.config.instances.first?.id }
        }
    }

    private var selectedIndex: Int? {
        guard let selectedID else { return nil }
        return store.config.instances.firstIndex { $0.id == selectedID }
    }

    // MARK: 左侧实例列表

    private var instanceListPane: some View {
        VStack(spacing: 0) {
            HStack {
                Text("实例 \(store.config.instances.count)")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    let item = MenuBarInstance(
                        name: "新实例",
                        enabled: true,
                        layout: .double,
                        topRow: [.token(.cpuUsage)],
                        bottomRow: [.token(.memUsage)]
                    )
                    store.config.instances.append(item)
                    selectedID = item.id
                } label: {
                    Image(systemName: "plus")
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)

            Divider()

            List(selection: $selectedID) {
                ForEach($store.config.instances) { $inst in
                    HStack(spacing: 8) {
                        Toggle("", isOn: $inst.enabled)
                            .labelsHidden()
                            .toggleStyle(.checkbox)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(inst.name)
                                .font(.system(size: 12.5, weight: .medium))
                            Text("\(inst.layout.title) · \(inst.topRow.count + inst.bottomRow.count) 项")
                                .font(.system(size: 10.5))
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Button {
                            deleteInstance(inst.id)
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                    .tag(inst.id)
                }
                .onMove { from, to in
                    store.config.instances.move(fromOffsets: from, toOffset: to)
                }
            }
            .listStyle(.inset)

            if let importError {
                Text(importError)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.red)
                    .padding(6)
            }

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                Button { importInstances() } label: {
                    Label("导入实例…", systemImage: "square.and.arrow.down")
                        .font(.system(size: 11.5))
                }
                .buttonStyle(.plain)

                Button { exportInstances() } label: {
                    Label("导出全部实例…", systemImage: "square.and.arrow.up")
                        .font(.system(size: 11.5))
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
        }
    }

    // MARK: 右侧实例详情编辑

    private func instanceEditorPane(index idx: Int) -> some View {
        let inst = $store.config.instances[idx]
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                MenuBarPreviewBar(store: store)

                GroupBox {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label("名称", systemImage: "tag.fill")
                                .frame(width: 90, alignment: .leading)
                            TextField("实例名称", text: inst.name)
                                .textFieldStyle(.roundedBorder)
                        }
                        Divider()
                        HStack {
                            Label("布局", systemImage: "rectangle.split.2x1.fill")
                                .frame(width: 90, alignment: .leading)
                            Picker("", selection: inst.layout) {
                                ForEach(MenuBarInstance.Layout.allCases, id: \.self) { l in
                                    Text(l.title).tag(l)
                                }
                            }
                            .pickerStyle(.segmented)
                        }
                    }
                    .padding(4)
                }

                // 菜单栏条带
                Text("菜单栏条带（点击元素可删除）")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)

                GroupBox {
                    VStack(alignment: .leading, spacing: 10) {
                        rowEditor(title: "上行", elements: inst.topRow)
                        if inst.wrappedValue.layout != .single {
                            Divider()
                            rowEditor(title: "下行", elements: inst.bottomRow)
                        }
                    }
                    .padding(4)
                }

                // 元素库
                HStack {
                    Text("元素库")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    if inst.wrappedValue.layout != .single {
                        Picker("添加到", selection: $editingTargetRow) {
                            Text("上行").tag(RowTarget.top)
                            Text("下行").tag(RowTarget.bottom)
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 140)
                    }
                }

                tokenPalette(index: idx)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
    }

    private func rowEditor(title: String, elements: Binding<[MenuBarElement]>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(title)  \(elements.wrappedValue.count) 项")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)

            if elements.wrappedValue.isEmpty {
                Text("空（点击下方元素库添加）")
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
                    .padding(6)
            } else {
                FlowTokenWrap(elements: elements.wrappedValue) { el in
                    elements.wrappedValue.removeAll { $0.id == el.id }
                }
            }
        }
    }

    private func tokenPalette(index idx: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("系统与性能指标")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 98), spacing: 6)], spacing: 6) {
                ForEach(MetricToken.allCases.filter { !$0.isAI }) { token in
                    Button(token.title) {
                        appendElement(.token(token), index: idx)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }

            Text("AI 编程额度与用量（E0）")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .padding(.top, 4)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 108), spacing: 6)], spacing: 6) {
                ForEach(MetricToken.allCases.filter(\.isAI)) { token in
                    Button(token.title) {
                        appendElement(.token(token), index: idx)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }

            Text("图标与分隔符")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .padding(.top, 4)

            HStack(spacing: 6) {
                ForEach(["arrow.up", "arrow.down", "cpu", "sparkles", "bolt.fill"], id: \.self) { sym in
                    Button {
                        appendElement(.symbol(sym), index: idx)
                    } label: {
                        Image(systemName: sym)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
                ForEach(["C", "X", "·", "/", "周"], id: \.self) { txt in
                    Button("\"\(txt)\"") {
                        appendElement(.text(txt), index: idx)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        }
    }

    private func appendElement(_ el: MenuBarElement, index idx: Int) {
        if store.config.instances[idx].layout == .single || editingTargetRow == .top {
            store.config.instances[idx].topRow.append(el)
        } else {
            store.config.instances[idx].bottomRow.append(el)
        }
    }

    private func deleteInstance(_ id: UUID) {
        store.config.instances.removeAll { $0.id == id }
        if selectedID == id { selectedID = store.config.instances.first?.id }
    }

    private func exportInstances() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "NotchHub-Instances.json"
        if panel.runModal() == .OK, let url = panel.url,
           let data = try? ConfigStore.exportInstances(store.config.instances) {
            try? data.write(to: url)
        }
    }

    private func importInstances() {
        importError = nil
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            do {
                let data = try Data(contentsOf: url)
                let imported = try ConfigStore.importInstances(from: data)
                store.config.instances = imported
                selectedID = imported.first?.id
            } catch {
                importError = "导入失败：JSON 格式不匹配"
            }
        }
    }
}

private struct FlowTokenWrap: View {
    let elements: [MenuBarElement]
    let onRemove: (MenuBarElement) -> Void

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 82), spacing: 6)], alignment: .leading, spacing: 6) {
            ForEach(elements) { el in
                Button {
                    onRemove(el)
                } label: {
                    HStack(spacing: 4) {
                        if case .symbol(let sym) = el.kind {
                            Image(systemName: sym).font(.system(size: 10.5))
                        } else {
                            Text(el.displayTag).font(.system(size: 11))
                        }
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }
}
