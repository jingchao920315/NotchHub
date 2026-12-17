import AppKit
import CoreModel
import SwiftUI
import UniformTypeIdentifiers

// MARK: - 菜单栏扩展条与交互式元素编辑器

struct InstancesSettingsView: View {
    @Bindable var store: MetricsStore
    @State private var selectedID: UUID?
    @State private var editingTargetRow: RowTarget = .top
    @State private var selectedElementID: UUID?
    @State private var hoveredElementID: UUID?
    @State private var hoveredInstanceID: UUID?
    @State private var paletteCategory: PaletteCategory = .all
    @State private var searchText: String = ""
    @State private var customTextInput: String = ""
    @State private var importError: String?

    @Environment(\.colorScheme) private var colorScheme

    enum RowTarget { case top, bottom }

    enum PaletteCategory: String, CaseIterable, Identifiable {
        case all = "全部"
        case system = "系统性能"
        case ai = "AI 额度"
        case symbols = "图标与文本"
        var id: String { rawValue }
    }

    var body: some View {
        let accent = ThemePalette.accent(for: store.config.accentTheme)
        HStack(spacing: 0) {
            instanceListPane(accent: accent)
                .frame(width: 248)

            Divider()

            if let idx = selectedIndex {
                instanceEditorPane(index: idx, accent: accent)
            } else if store.config.instances.isEmpty {
                emptyInstancesGallery(accent: accent)
            } else {
                ContentUnavailableView("选择一个菜单栏扩展条", systemImage: "menubar.rectangle")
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

    // MARK: - 左侧扩展条列表

    private func instanceListPane(accent: Color) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Text("扩展条 \(store.config.instances.count)")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()

                Menu {
                    ForEach(MenuBarInstance.presets()) { preset in
                        Button {
                            addPreset(preset)
                        } label: {
                            Label(preset.name, systemImage: "sparkles.rectangle.stack")
                        }
                    }
                } label: {
                    Label("模板", systemImage: "square.stack")
                        .font(.system(size: 11, weight: .medium))
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                Button {
                    addBlankInstance()
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(width: 22, height: 22)
                        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                .buttonStyle(.plain)
                .help("新建空白扩展条")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)

            Divider()

            if store.config.instances.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "menubar.rectangle")
                        .font(.system(size: 24))
                        .foregroundStyle(.tertiary)
                    Text("默认未启用扩展条")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                    Text("右侧可一键新建或选用模板")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.tertiary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(selection: $selectedID) {
                    ForEach($store.config.instances) { $inst in
                        let hovered = hoveredInstanceID == inst.id
                        HStack(spacing: 8) {
                            Toggle("", isOn: $inst.enabled)
                                .labelsHidden()
                                .toggleStyle(.checkbox)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(inst.name)
                                    .font(.system(size: 12.5, weight: .medium))
                                    .lineLimit(1)
                                HStack(spacing: 4) {
                                    Text(inst.layout.title)
                                        .font(.system(size: 9.5, weight: .medium))
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(Color.primary.opacity(0.07), in: Capsule())
                                    Text("\(inst.topRow.count + inst.bottomRow.count) 项")
                                        .font(.system(size: 10))
                                }
                                .foregroundStyle(.secondary)
                            }

                            Spacer(minLength: 4)

                            if hovered || selectedID == inst.id {
                                HStack(spacing: 4) {
                                    Button {
                                        duplicateInstance(inst)
                                    } label: {
                                        Image(systemName: "doc.on.doc")
                                            .font(.system(size: 10.5))
                                            .foregroundStyle(.secondary)
                                    }
                                    .buttonStyle(.plain)
                                    .help("复制扩展条")

                                    Button {
                                        deleteInstance(inst.id)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 10.5))
                                            .foregroundStyle(.secondary)
                                    }
                                    .buttonStyle(.plain)
                                    .help("删除扩展条")
                                }
                            }
                        }
                        .padding(.vertical, 2)
                        .onHover { inside in
                            hoveredInstanceID = inside ? inst.id : (hoveredInstanceID == inst.id ? nil : hoveredInstanceID)
                        }
                        .tag(inst.id)
                    }
                    .onMove { from, to in
                        store.config.instances.move(fromOffsets: from, toOffset: to)
                    }
                }
                .listStyle(.inset)
            }

            if let importError {
                Text(importError)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.red)
                    .padding(6)
            }

            Divider()

            HStack(spacing: 12) {
                Button { importInstances() } label: {
                    Label("导入…", systemImage: "square.and.arrow.down")
                        .font(.system(size: 11.5))
                }
                .buttonStyle(.plain)

                Spacer()

                Button { exportInstances() } label: {
                    Label("导出…", systemImage: "square.and.arrow.up")
                        .font(.system(size: 11.5))
                }
                .buttonStyle(.plain)
                .disabled(store.config.instances.isEmpty)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
    }

    // MARK: - 默认空状态与预设模板画廊

    private func emptyInstancesGallery(accent: Color) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                MenuBarPreviewBar(store: store)
                    .padding(.horizontal, -16)

                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        Image(systemName: "menubar.rectangle")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(accent)
                            .frame(width: 40, height: 40)
                            .background(accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                        VStack(alignment: .leading, spacing: 3) {
                            Text("暂未配置菜单栏扩展条")
                                .font(.system(size: 15, weight: .bold))
                            Text("默认保持刘海屏两侧菜单栏简洁；如需直接在菜单栏平铺网速、AI 额度或温度读数，可点击下方按钮新建或一键添加常用模板。")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                        }
                    }

                    Button {
                        addBlankInstance()
                    } label: {
                        Label("新建空白扩展条", systemImage: "plus.circle.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(accent)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.8)
                )

                Text("一键添加预设模板")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.secondary)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(MenuBarInstance.presets()) { preset in
                        Button {
                            addPreset(preset)
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(preset.name)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    Text(preset.layout.title)
                                        .font(.system(size: 10, weight: .medium))
                                        .foregroundStyle(accent)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(accent.opacity(0.12), in: Capsule())
                                }
                                let summary = (preset.topRow + preset.bottomRow).map { el -> String in
                                    switch el.kind {
                                    case .token(let t): t.cleanTitle
                                    case .symbol(let s): "[\(s)]"
                                    case .text(let txt): txt
                                    }
                                }.joined(separator: " · ")
                                Text(summary)
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.8)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 20)
        }
    }

    // MARK: - 右侧详情编辑

    private func instanceEditorPane(index idx: Int, accent: Color) -> some View {
        let inst = $store.config.instances[idx]
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                MenuBarPreviewBar(store: store)
                    .padding(.horizontal, -16)

                GroupBox {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label("名称", systemImage: "tag.fill")
                                .frame(width: 90, alignment: .leading)
                            TextField("扩展条名称", text: inst.name)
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

                // 交互式菜单栏条带编辑器
                HStack {
                    Text("条带内容编排")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("点击条带切换添加目标 · 拖拽或点 ‹ › 调整顺序")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.tertiary)
                }

                VStack(spacing: 10) {
                    interactiveRowCard(
                        title: "上行",
                        target: .top,
                        isSingle: inst.wrappedValue.layout == .single,
                        elements: inst.topRow,
                        accent: accent
                    )
                    if inst.wrappedValue.layout != .single {
                        interactiveRowCard(
                            title: "下行",
                            target: .bottom,
                            isSingle: false,
                            elements: inst.bottomRow,
                            accent: accent
                        )
                    }
                }

                // 分类筛选 + 搜索元素库
                tokenPaletteSection(index: idx, accent: accent)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 20)
        }
    }

    private func interactiveRowCard(
        title: String,
        target: RowTarget,
        isSingle: Bool,
        elements: Binding<[MenuBarElement]>,
        accent: Color
    ) -> some View {
        let isActiveTarget = isSingle || editingTargetRow == target
        let rowItems = elements.wrappedValue

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 11.5, weight: .semibold))
                Text("\(rowItems.count) 项")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)

                if isActiveTarget {
                    Text("当前添加目标")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(accent)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(accent.opacity(0.14), in: Capsule())
                }

                Spacer()

                if !rowItems.isEmpty {
                    Button("清空") {
                        withAnimation(.easeOut(duration: 0.15)) {
                            elements.wrappedValue.removeAll()
                            selectedElementID = nil
                        }
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                }
            }

            if rowItems.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "plus.square.dashed")
                        .font(.system(size: 13))
                    Text("空条带 · 点击下方任意元素添加到此行")
                        .font(.system(size: 11))
                }
                .foregroundStyle(.tertiary)
                .frame(maxWidth: .infinity, minHeight: 34)
                .background(Color.primary.opacity(0.025), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            } else {
                WrappingTokenFlowLayout(horizontalSpacing: 7, verticalSpacing: 7) {
                    ForEach(Array(rowItems.enumerated()), id: \.element.id) { pos, el in
                        tokenChip(
                            element: el,
                            index: pos,
                            total: rowItems.count,
                            accent: accent,
                            onMove: { delta in
                                moveElement(in: elements, from: pos, delta: delta)
                            },
                            onRemove: {
                                withAnimation(.easeOut(duration: 0.14)) {
                                    elements.wrappedValue.removeAll { $0.id == el.id }
                                    if selectedElementID == el.id { selectedElementID = nil }
                                }
                            }
                        )
                        .draggable(el.id.uuidString)
                        .dropDestination(for: String.self) { items, _ in
                            guard let draggedStr = items.first,
                                  let draggedUUID = UUID(uuidString: draggedStr),
                                  let fromIdx = elements.wrappedValue.firstIndex(where: { $0.id == draggedUUID }),
                                  let toIdx = elements.wrappedValue.firstIndex(where: { $0.id == el.id }),
                                  fromIdx != toIdx else {
                                return false
                            }
                            withAnimation(.easeInOut(duration: 0.16)) {
                                elements.wrappedValue.move(
                                    fromOffsets: IndexSet(integer: fromIdx),
                                    toOffset: toIdx > fromIdx ? toIdx + 1 : toIdx
                                )
                            }
                            return true
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isActiveTarget ? accent.opacity(colorScheme == .dark ? 0.075 : 0.05) : Color.primary.opacity(0.035))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(isActiveTarget ? accent.opacity(0.45) : Color.primary.opacity(0.08), lineWidth: isActiveTarget ? 1.1 : 0.7)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            if !isSingle {
                withAnimation(.easeOut(duration: 0.12)) {
                    editingTargetRow = target
                }
            }
        }
    }

    private func tokenChip(
        element: MenuBarElement,
        index: Int,
        total: Int,
        accent: Color,
        onMove: @escaping (Int) -> Void,
        onRemove: @escaping () -> Void
    ) -> some View {
        let isSelected = selectedElementID == element.id
        let isHovered = hoveredElementID == element.id
        let showActions = isSelected || isHovered
        let chipTint: Color = switch element.kind {
        case .token(let tok): tok.isAI ? accent : Color.cyan
        case .symbol: Color.secondary
        case .text: Color.primary
        }

        return HStack(spacing: 5) {
            switch element.kind {
            case .token(let tok):
                Image(systemName: tok.symbol)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(chipTint)
                Text(tok.cleanTitle)
                    .font(.system(size: 11.5, weight: .medium))
                Text(store.formatToken(tok))
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(Color.primary.opacity(0.06), in: Capsule())
            case .symbol(let sym):
                Image(systemName: sym)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.primary)
            case .text(let txt):
                Text("\"\(txt)\"")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(.primary)
            }

            if showActions {
                HStack(spacing: 2) {
                    if index > 0 {
                        chipActionButton("chevron.left", help: "左移") { onMove(-1) }
                    }
                    if index < total - 1 {
                        chipActionButton("chevron.right", help: "右移") { onMove(1) }
                    }
                    chipActionButton("xmark.circle.fill", tint: .secondary, help: "移除") { onRemove() }
                }
                .padding(.leading, 2)
                .transition(.opacity.combined(with: .scale(scale: 0.9)))
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5.5)
        .background(
            Capsule()
                .fill(chipFill(for: element.kind, selected: isSelected, chipTint: chipTint))
        )
        .overlay(
            Capsule()
                .strokeBorder(
                    isSelected ? accent.opacity(0.8) : chipTint.opacity(0.26),
                    lineWidth: isSelected ? 1.2 : 0.75
                )
        )
        .contentShape(Capsule())
        .onHover { inside in
            withAnimation(.easeOut(duration: 0.12)) {
                hoveredElementID = inside ? element.id : (hoveredElementID == element.id ? nil : hoveredElementID)
            }
        }
        .onTapGesture {
            withAnimation(.easeOut(duration: 0.12)) {
                selectedElementID = (selectedElementID == element.id) ? nil : element.id
            }
        }
    }

    private func chipFill(for kind: MenuBarElement.Kind, selected: Bool, chipTint: Color) -> Color {
        if selected { return chipTint.opacity(0.20) }
        switch kind {
        case .token:
            return chipTint.opacity(colorScheme == .dark ? 0.11 : 0.08)
        case .symbol, .text:
            return Color.primary.opacity(colorScheme == .dark ? 0.09 : 0.06)
        }
    }

    private func chipActionButton(
        _ symbol: String,
        tint: Color = .primary,
        help: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 15, height: 15)
        }
        .buttonStyle(.plain)
        .help(help)
    }

    // MARK: - 元素库（分类筛选 + 搜索 + 实时值）

    private func tokenPaletteSection(index idx: Int, accent: Color) -> some View {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let systemTokens = MetricToken.allCases.filter { !$0.isAI && matchesQuery($0, query: query) }
        let aiTokens = MetricToken.allCases.filter { $0.isAI && matchesQuery($0, query: query) }

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("元素库")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.secondary)

                Spacer()

                HStack(spacing: 5) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    TextField("搜索指标或模型…", text: $searchText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 11.5))
                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(.tertiary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .frame(width: 190)
                .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            }

            HStack(spacing: 6) {
                ForEach(PaletteCategory.allCases) { cat in
                    let active = paletteCategory == cat
                    Button {
                        withAnimation(.easeOut(duration: 0.12)) {
                            paletteCategory = cat
                        }
                    } label: {
                        Text(cat.rawValue)
                            .font(.system(size: 11, weight: active ? .semibold : .medium))
                            .foregroundStyle(active ? Color.primary : Color.secondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(
                                Capsule().fill(active ? accent.opacity(0.18) : Color.primary.opacity(0.05))
                            )
                            .overlay(
                                Capsule().strokeBorder(active ? accent.opacity(0.5) : Color.clear, lineWidth: 0.9)
                            )
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }

            if (paletteCategory == .all || paletteCategory == .system), !systemTokens.isEmpty {
                Text("系统与性能指标")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 132), spacing: 7)], spacing: 7) {
                    ForEach(systemTokens) { token in
                        paletteTokenCard(token, tint: .cyan) {
                            appendElement(.token(token), index: idx)
                        }
                    }
                }
            }

            if (paletteCategory == .all || paletteCategory == .ai), !aiTokens.isEmpty {
                Text("AI 编程额度")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 138), spacing: 7)], spacing: 7) {
                    ForEach(aiTokens) { token in
                        paletteTokenCard(token, tint: accent) {
                            appendElement(.token(token), index: idx)
                        }
                    }
                }
            }

            if paletteCategory == .all || paletteCategory == .symbols {
                Text("图标、常用标识与自定义分隔符")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)

                VStack(alignment: .leading, spacing: 8) {
                    WrappingTokenFlowLayout(horizontalSpacing: 6, verticalSpacing: 6) {
                        ForEach([
                            "arrow.up", "arrow.down", "cpu", "sparkles", "bolt.fill",
                            "wifi", "battery.75", "thermometer.medium", "memorychip", "pawprint.fill",
                        ], id: \.self) { sym in
                            Button {
                                appendElement(.symbol(sym), index: idx)
                            } label: {
                                Image(systemName: sym)
                                    .font(.system(size: 11.5, weight: .medium))
                                    .frame(width: 28, height: 24)
                                    .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }

                        ForEach(["C", "X", "Q", "K", "OC", "·", "/", "|", "周"], id: \.self) { txt in
                            Button {
                                appendElement(.text(txt), index: idx)
                            } label: {
                                Text("\"\(txt)\"")
                                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                                    .padding(.horizontal, 8)
                                    .frame(height: 24)
                                    .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    HStack(spacing: 6) {
                        TextField("输入自定义短文本（如 DeepSeek、·）", text: $customTextInput)
                            .textFieldStyle(.roundedBorder)
                            .font(.system(size: 11.5))
                            .frame(maxWidth: 240)
                            .onSubmit {
                                commitCustomText(index: idx)
                            }
                        Button("添加到当前行") {
                            commitCustomText(index: idx)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .disabled(customTextInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }
        }
    }

    private func paletteTokenCard(_ token: MetricToken, tint: Color, onAdd: @escaping () -> Void) -> some View {
        Button(action: onAdd) {
            HStack(spacing: 6) {
                Image(systemName: token.symbol)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 16)

                Text(token.cleanTitle)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Spacer(minLength: 2)

                Text(store.formatToken(token))
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(tint.opacity(0.75))
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6.5)
            .background(Color.primary.opacity(colorScheme == .dark ? 0.055 : 0.04), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.7)
            )
        }
        .buttonStyle(.plain)
    }

    private func matchesQuery(_ token: MetricToken, query: String) -> Bool {
        if query.isEmpty { return true }
        return token.cleanTitle.lowercased().contains(query) || token.rawValue.lowercased().contains(query)
    }

    // MARK: - 操作方法

    private func addBlankInstance() {
        let item = MenuBarInstance(
            name: "自定义条 \(store.config.instances.count + 1)",
            enabled: true,
            layout: .double,
            topRow: [.token(.cpuUsage)],
            bottomRow: [.token(.memUsage)]
        )
        store.config.instances.append(item)
        selectedID = item.id
    }

    private func addPreset(_ preset: MenuBarInstance) {
        let item = MenuBarInstance(
            name: preset.name,
            enabled: true,
            layout: preset.layout,
            topRow: preset.topRow.map { MenuBarElement(kind: $0.kind) },
            bottomRow: preset.bottomRow.map { MenuBarElement(kind: $0.kind) }
        )
        store.config.instances.append(item)
        selectedID = item.id
    }

    private func duplicateInstance(_ inst: MenuBarInstance) {
        let copy = MenuBarInstance(
            name: "\(inst.name) 副本",
            enabled: inst.enabled,
            layout: inst.layout,
            topRow: inst.topRow.map { MenuBarElement(kind: $0.kind) },
            bottomRow: inst.bottomRow.map { MenuBarElement(kind: $0.kind) }
        )
        store.config.instances.append(copy)
        selectedID = copy.id
    }

    private func appendElement(_ el: MenuBarElement, index idx: Int) {
        withAnimation(.easeOut(duration: 0.14)) {
            if store.config.instances[idx].layout == .single || editingTargetRow == .top {
                store.config.instances[idx].topRow.append(el)
            } else {
                store.config.instances[idx].bottomRow.append(el)
            }
        }
    }

    private func commitCustomText(index idx: Int) {
        let trimmed = customTextInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        appendElement(.text(trimmed), index: idx)
        customTextInput = ""
    }

    private func moveElement(in elements: Binding<[MenuBarElement]>, from index: Int, delta: Int) {
        let target = index + delta
        guard elements.wrappedValue.indices.contains(index),
              elements.wrappedValue.indices.contains(target) else { return }
        withAnimation(.easeInOut(duration: 0.14)) {
            elements.wrappedValue.swapAt(index, target)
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

// MARK: - 自然换行流式布局

private struct WrappingTokenFlowLayout: Layout {
    var horizontalSpacing: CGFloat = 6
    var verticalSpacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = proposal.width ?? .infinity
        var lineW: CGFloat = 0
        var lineH: CGFloat = 0
        var totalH: CGFloat = 0
        var maxLineW: CGFloat = 0

        for sub in subviews {
            let sz = sub.sizeThatFits(.unspecified)
            if lineW > 0 && lineW + horizontalSpacing + sz.width > maxW {
                totalH += lineH + verticalSpacing
                maxLineW = max(maxLineW, lineW)
                lineW = sz.width
                lineH = sz.height
            } else {
                lineW = lineW == 0 ? sz.width : lineW + horizontalSpacing + sz.width
                lineH = max(lineH, sz.height)
            }
        }
        totalH += lineH
        maxLineW = max(maxLineW, lineW)
        return CGSize(width: proposal.width ?? maxLineW, height: totalH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var lineH: CGFloat = 0

        for sub in subviews {
            let sz = sub.sizeThatFits(.unspecified)
            if x > bounds.minX && x + sz.width > bounds.maxX {
                x = bounds.minX
                y += lineH + verticalSpacing
                lineH = 0
            }
            sub.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(sz))
            x += sz.width + horizontalSpacing
            lineH = max(lineH, sz.height)
        }
    }
}
