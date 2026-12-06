import SwiftUI

struct DeviceView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        Form {
            Section(header: Text("连接")) {
                HStack {
                    Text("设备地址")
                    Spacer()
                    Text(store.host)
                        .foregroundColor(MoInkTheme.muted)
                }
                HStack {
                    Text("状态")
                    Spacer()
                    Text(store.isReachable ? "在线" : "未连接")
                        .foregroundColor(store.isReachable ? .green : .red)
                }
                Button {
                    store.refresh()
                } label: {
                    HStack {
                        Text("刷新设备信息")
                        Spacer()
                        if store.busy { ProgressView() }
                    }
                }
                .disabled(store.busy)
            }

            if let info = store.info {
                Section(header: Text("设备")) {
                    row("版本", info.versionText)
                    row("面板", info.panel ?? "--")
                    row("API", info.api.map { String($0) } ?? "--")
                    row("可用内存", info.heapText)
                    row("运行时间", info.uptime.map { "\($0 / 60) 分 \($0 % 60) 秒" } ?? "--")
                    row("供电", info.usb == true ? "USB" : "电池")
                    row("电池", info.batteryText)
                }

                Section(header: Text("网络")) {
                    row("STA", info.sta_connected == true ? "已连接" : "未连接")
                    row("WiFi", info.sta_ssid ?? "--")
                    row("IP", info.sta_ip ?? "--")
                    row("信号", info.sta_rssi.map { "\($0) dBm" } ?? "--")
                    row("热点转发", info.napt == true ? "开" : "关")
                }

                Section(header: Text("图库")) {
                    row("张数", info.store_count.map { String($0) } ?? "--")
                    row("当前", info.store_cur.map { String($0) } ?? "--")
                    row("槽位", info.store_slots.map { String($0) } ?? "--")
                }
            } else {
                Section {
                    Text("还没有连上设备。到「设置」填设备 IP，或先连设备热点。")
                        .foregroundColor(MoInkTheme.muted)
                }
            }

            if !store.message.isEmpty {
                Section(header: Text("消息")) {
                    Text(store.message)
                        .foregroundColor(store.lastError == nil ? MoInkTheme.muted : .red)
                }
            }
        }
        .navigationTitle("设备")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundColor(MoInkTheme.muted)
                .multilineTextAlignment(.trailing)
        }
    }
}

