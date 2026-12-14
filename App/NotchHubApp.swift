import SwiftUI

@main
struct NotchHubApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        // 菜单栏常驻应用（LSUIElement = true），设置窗口由 AppDelegate 按需懒创建，避免启动弹出主窗
        Settings {
            EmptyView()
        }
    }
}
