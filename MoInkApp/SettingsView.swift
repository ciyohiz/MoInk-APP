import SwiftUI
import Foundation
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @State private var hostDraft = ""
    @State private var showImporter = false
    @State private var showFactoryAlert = false

    var body: some View {
        Form {
            Section(header: Text("设备地址"),
                    footer: Text("同一 WiFi 填设备 STA IP；连设备热点填 192.168.4.1。")) {
                TextField("192.168.4.1", text: $hostDraft)
                    .keyboardType(.URL)
                Button("保存地址并连接") {
                    store.saveHost(hostDraft)
                }
                .disabled(store.busy)
            }

            Section(header: Text("网络"),
                    footer: Text("第一次用设备热点连上后，可以先在这里把家里 WiFi 存进去。")) {
                NavigationLink(destination: NetworkView().environmentObject(store)) {
                    HStack {
                        Text("WiFi 配网")
                        Spacer()
                        Text(store.net?.statusText ?? "")
                            .font(.system(size: 12))
                            .foregroundColor(MoInkTheme.muted)
                    }
                }
            }

            Section(header: Text("固件升级"),
                    footer: Text("只接受 .bin 固件。升级会重启设备，设置与图库保留；上传中断不要断电。")) {
                Button {
                    showImporter = true
                } label: {
                    HStack {
                        Text("选择 .bin 固件")
                        Spacer()
                        if store.busy { ProgressView() }
                    }
                }
                .disabled(store.busy)
            }

            Section(header: Text("设备操作")) {
                Button("重启设备") { store.reboot() }
                    .disabled(store.busy)
                Button("恢复出厂") { showFactoryAlert = true }
                    .foregroundColor(.red)
                    .disabled(store.busy)
            }

            Section(header: Text("关于")) {
                HStack {
                    Text("App")
                    Spacer()
                    Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1.0")
                        .foregroundColor(MoInkTheme.muted)
                }
                HStack {
                    Text("设备")
                    Spacer()
                    Text(store.info?.versionText ?? "未连接")
                        .foregroundColor(MoInkTheme.muted)
                }
                Text("墨印 MoInk · TrollStore 免签版")
                    .font(.system(size: 12))
                    .foregroundColor(MoInkTheme.muted)
                HStack {
                    Text("蓝牙直连")
                    Spacer()
                    Text("第二阶段")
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
        .navigationTitle("设置")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            hostDraft = store.host
            store.refreshNet()
        }
        .fileImporter(isPresented: $showImporter,
                      allowedContentTypes: [.data],
                      allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first { store.uploadFirmware(url: url) }
            case .failure(let error):
                store.message = "选择文件失败：\(error.localizedDescription)"
            }
        }
        .alert(isPresented: $showFactoryAlert) {
            Alert(title: Text("恢复出厂？"),
                  message: Text("热点、WiFi、GPIO、日历与图库都会清空，设备会重新启动。"),
                  primaryButton: .destructive(Text("恢复")) { store.factoryReset() },
                  secondaryButton: .cancel())
        }
    }
}
