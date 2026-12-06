import Foundation
import Combine

final class AppStore: ObservableObject {
    @Published var host: String
    @Published var info: DeviceInfo?
    @Published var calendar: CalendarState?
    @Published var net: NetState?
    @Published var scanResults: [ScanEntry] = []
    @Published var carousel: CarouselState?
    @Published var message: String = ""
    @Published var busy: Bool = false
    @Published var lastError: String?

    private var client: WiFiDeviceClient

    init() {
        let saved = UserDefaults.standard.string(forKey: "moink.host") ?? "192.168.4.1"
        self.host = saved
        self.client = WiFiDeviceClient(host: saved)
    }

    var isReachable: Bool {
        info != nil
    }

    func saveHost(_ raw: String) {
        let value = WiFiDeviceClient.normalize(raw)
        guard !value.isEmpty else {
            setMessage("设备地址不能为空", error: true)
            return
        }
        host = value
        client = WiFiDeviceClient(host: value)
        info = nil
        calendar = nil
        net = nil
        carousel = nil
        scanResults = []
        UserDefaults.standard.set(value, forKey: "moink.host")
        setMessage("地址已保存，正在连接 \(value)…")
        refresh()
    }

    func refresh() {
        busy = true
        lastError = nil
        let group = DispatchGroup()
        var firstError: Error?

        group.enter()
        client.get("/api/info") { [weak self] (result: Result<DeviceInfo, Error>) in
            DispatchQueue.main.async {
                switch result {
                case .success(let value):
                    self?.info = value
                case .failure(let error):
                    if firstError == nil { firstError = error }
                }
                group.leave()
            }
        }

        group.enter()
        client.get("/api/calendar") { [weak self] (result: Result<CalendarState, Error>) in
            DispatchQueue.main.async {
                switch result {
                case .success(let value):
                    self?.calendar = value
                case .failure(let error):
                    if firstError == nil { firstError = error }
                }
                group.leave()
            }
        }

        group.notify(queue: .main) { [weak self] in
            guard let self = self else { return }
            self.busy = false
            if let error = firstError {
                self.lastError = error.localizedDescription
                self.setMessage(error.localizedDescription, error: true)
            } else {
                self.lastError = nil
                self.setMessage("已连接 \(self.host)")
            }
        }
    }

    func refreshNet() {
        client.get("/api/net") { [weak self] (result: Result<NetState, Error>) in
            DispatchQueue.main.async {
                switch result {
                case .success(let value):
                    self?.net = value
                case .failure(let error):
                    self?.setMessage(error.localizedDescription, error: true)
                }
            }
        }
    }

    func scanWiFi() {
        busy = true
        client.get("/api/scan") { [weak self] (result: Result<ScanState, Error>) in
            DispatchQueue.main.async {
                self?.busy = false
                switch result {
                case .success(let value):
                    self?.scanResults = value.list ?? []
                    self?.setMessage("扫描到 \(self?.scanResults.count ?? 0) 个 WiFi")
                case .failure(let error):
                    self?.setMessage("扫描失败：\(error.localizedDescription)", error: true)
                }
            }
        }
    }

    func addWiFi(ssid: String, password: String) {
        let name = ssid.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            setMessage("WiFi 名称不能为空", error: true)
            return
        }
        let query = [URLQueryItem(name: "action", value: "add"),
                     URLQueryItem(name: "ssid", value: name),
                     URLQueryItem(name: "pass", value: password)]
        postNet(query, ok: "已保存 WiFi：\(name)")
    }

    func deleteWiFi(at index: Int) {
        postNet([URLQueryItem(name: "action", value: "del"),
                 URLQueryItem(name: "idx", value: String(index))],
                ok: "已删除该 WiFi")
    }

    private func postNet(_ query: [URLQueryItem], ok: String) {
        busy = true
        client.post("/api/net", query: query) { [weak self] result in
            DispatchQueue.main.async {
                self?.busy = false
                switch result {
                case .success:
                    self?.setMessage(ok)
                    self?.refreshNet()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        self?.refresh()
                    }
                case .failure(let error):
                    self?.setMessage(error.localizedDescription, error: true)
                }
            }
        }
    }

    func refreshGallery() {
        client.get("/api/carousel/list") { [weak self] (result: Result<CarouselState, Error>) in
            DispatchQueue.main.async {
                switch result {
                case .success(let value):
                    self?.carousel = value
                case .failure(let error):
                    self?.setMessage(error.localizedDescription, error: true)
                }
            }
        }
    }

    func deleteGallery(slot: Int) {
        busy = true
        client.post("/api/carousel/delete", query: [URLQueryItem(name: "slot", value: String(slot))]) { [weak self] result in
            DispatchQueue.main.async {
                self?.busy = false
                switch result {
                case .success:
                    self?.setMessage("已删除第 \(slot) 张")
                    self?.refreshGallery()
                    self?.refresh()
                case .failure(let error):
                    self?.setMessage(error.localizedDescription, error: true)
                    self?.refreshGallery()
                }
            }
        }
    }

    func showGallery(slot: Int) {
        busy = true
        client.post("/api/carousel/show", query: [URLQueryItem(name: "slot", value: String(slot))]) { [weak self] result in
            DispatchQueue.main.async {
                self?.busy = false
                switch result {
                case .success:
                    self?.setMessage("已切到第 \(slot) 张，屏幕正在刷新")
                    self?.refreshGallery()
                case .failure(let error):
                    self?.setMessage(error.localizedDescription, error: true)
                }
            }
        }
    }

    func savePlan(_ text: String) {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        postCalendar([URLQueryItem(name: "action", value: "plan"),
                      URLQueryItem(name: "plan", value: value.isEmpty ? "~" : value)],
                     ok: "计划已保存")
    }

    func saveWeather(host: String, key: String) {
        let h = host.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !h.isEmpty else {
            setMessage("先填和风 API Host", error: true)
            return
        }
        var query = [URLQueryItem(name: "action", value: "wxcfg"),
                     URLQueryItem(name: "host", value: h)]
        let k = key.trimmingCharacters(in: .whitespacesAndNewlines)
        if !k.isEmpty { query.append(URLQueryItem(name: "key", value: k)) }
        postCalendar(query, ok: "凭据已保存，设备正在更新天气")
    }

    func requestWeatherNow() {
        postCalendar([URLQueryItem(name: "action", value: "wxnow")],
                     ok: "已请求设备立即更新")
    }

    func clearWeather() {
        postCalendar([URLQueryItem(name: "action", value: "wxclear")],
                     ok: "已清除和风凭据与天气")
    }

    func setLocation(lat: Double, lon: Double) {
        let latText = String(format: "%.6f", lat)
        let lonText = String(format: "%.6f", lon)
        postCalendar([URLQueryItem(name: "action", value: "wxloc"),
                      URLQueryItem(name: "lat", value: latText),
                      URLQueryItem(name: "lon", value: lonText)],
                     ok: "定位已写入：\(String(format: "%.2f", lat)), \(String(format: "%.2f", lon))")
    }

    func reboot() {
        busy = true
        client.post("/api/reboot") { [weak self] result in
            DispatchQueue.main.async {
                self?.busy = false
                switch result {
                case .success:
                    self?.setMessage("已发送重启，等设备重新上线")
                case .failure(let error):
                    // 重启会掐断连接，超时也可能是成功。
                    self?.setMessage("重启请求：\(error.localizedDescription)", error: false)
                }
            }
        }
    }

    func factoryReset() {
        busy = true
        client.post("/api/factory") { [weak self] result in
            DispatchQueue.main.async {
                self?.busy = false
                switch result {
                case .success:
                    self?.setMessage("已恢复出厂，热点会重新出现")
                case .failure(let error):
                    self?.setMessage("恢复出厂失败：\(error.localizedDescription)", error: true)
                }
            }
        }
    }

    func uploadFirmware(url: URL) {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            guard data.count > 1024 else {
                setMessage("文件太小，不像是固件", error: true)
                return
            }
            busy = true
            setMessage("正在上传 \(data.count / 1024) KB 固件…")
            client.uploadFirmware(data, filename: url.lastPathComponent) { [weak self] result in
                DispatchQueue.main.async {
                    self?.busy = false
                    switch result {
                    case .success(let text):
                        self?.setMessage("升级已提交：\(text)")
                        DispatchQueue.main.asyncAfter(deadline: .now() + 15) {
                            self?.refresh()
                        }
                    case .failure(let error):
                        self?.setMessage(error.localizedDescription, error: true)
                    }
                }
            }
        } catch {
            setMessage("读不了这个文件：\(error.localizedDescription)", error: true)
        }
    }

    private func postCalendar(_ query: [URLQueryItem], ok: String) {
        busy = true
        client.post("/api/calendar", query: query) { [weak self] result in
            DispatchQueue.main.async {
                self?.busy = false
                switch result {
                case .success:
                    self?.setMessage(ok)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                        self?.refresh()
                    }
                case .failure(let error):
                    self?.setMessage(error.localizedDescription, error: true)
                }
            }
        }
    }

    private func setMessage(_ text: String, error: Bool = false) {
        message = text
        lastError = error ? text : nil
    }
}
