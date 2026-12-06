import SwiftUI
import Foundation

struct CalendarView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var location: LocationController

    @State private var plan = ""
    @State private var weatherHost = ""
    @State private var weatherKey = ""
    @State private var locMessage = ""
    @State private var weatherNotice = ""
    @State private var showClearAlert = false
    @State private var showManual = false

    private let weekdays = ["日", "一", "二", "三", "四", "五", "六"]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                monthCard
                displayCard
                weatherCard
                planCard
                locationCard
                weatherConfigCard
                statusCard
            }
            .padding(14)
        }
        .background(MoInkTheme.paper.edgesIgnoringSafeArea(.all))
        .navigationTitle("日历")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            syncFields()
            store.syncTimeIfNeeded()
        }
        .onChange(of: store.calendar?.plan) { value in
            if let value = value, plan.isEmpty { plan = value }
        }
        .onChange(of: store.calendar?.wh) { value in
            if let value = value, weatherHost.isEmpty { weatherHost = value }
        }
        .alert(isPresented: $showClearAlert) {
            Alert(title: Text("清除和风凭据？"),
                  message: Text("会同时清掉屏上的天气，Host / Key 需要重新填。"),
                  primaryButton: .destructive(Text("清除")) { store.clearWeather() },
                  secondaryButton: .cancel())
        }
        .sheet(isPresented: $showManual) {
            ManualLocationView(lat: store.calendar?.wlat ?? 23.68,
                               lon: store.calendar?.wlon ?? 113.05) { lat, lon in
                store.setLocation(lat: lat, lon: lon)
            }
        }
    }

    private var monthCard: some View {
        VStack(spacing: 10) {
            Text(monthTitle)
                .font(.system(size: 26, weight: .bold))
                .foregroundColor(MoInkTheme.ink)
            Text(todayText)
                .font(.system(size: 12))
                .foregroundColor(MoInkTheme.muted)
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(weekdays, id: \.self) { w in
                    Text(w)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(w == "日" || w == "六" ? .red : MoInkTheme.muted)
                        .frame(maxWidth: .infinity)
                }
                ForEach(0..<monthCells.count, id: \.self) { index in
                    dayCell(monthCells[index])
                }
            }
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(MoInkTheme.line, lineWidth: 1))
    }

    private var displayCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("屏幕显示")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(MoInkTheme.muted)
                Spacer()
                Text(store.channel == .ble ? "蓝牙通道" : "WiFi 通道")
                    .font(.system(size: 11))
                    .foregroundColor(store.channel == .ble ? .orange : MoInkTheme.muted)
            }
            HStack(spacing: 8) {
                Button {
                    store.showCalendar()
                } label: {
                    Label("显示日历", systemImage: "calendar")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(store.busy)

                Button {
                    store.showPhoto()
                } label: {
                    Label("显示照片", systemImage: "photo")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(SecondaryButtonStyle())
                .disabled(store.busy)
            }
            Text(store.channel == .ble
                 ? "切换画面需要 WiFi；蓝牙只支持读取日历和改设置。"
                 : "会整屏刷新约 20 秒；设备上单击也可在照片/日历之间切换。")
                .font(.system(size: 11))
                .foregroundColor(MoInkTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(MoInkTheme.line, lineWidth: 1))
    }

    private var weatherCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("今日天气")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(MoInkTheme.muted)
                Spacer()
                if let c = store.calendar, c.wx == 1 {
                    Text(c.updatedText)
                        .font(.system(size: 11))
                        .foregroundColor(MoInkTheme.muted)
                }
            }
            if let c = store.calendar, c.wx == 1 {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(c.wt ?? "--")
                        .font(.system(size: 46, weight: .bold))
                        .foregroundColor(MoInkTheme.ink)
                    Text("°C")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.red)
                    Text(c.wc ?? "")
                        .font(.system(size: 24, weight: .medium))
                        .foregroundColor(MoInkTheme.ink)
                }
                Text(c.weatherStatusText)
                    .font(.system(size: 12))
                    .foregroundColor(MoInkTheme.muted)
            } else {
                Text(store.calendar?.weatherStatusText ?? "还没有天气数据")
                    .font(.system(size: 15))
                    .foregroundColor(MoInkTheme.muted)
                Text("先在下面填和风 Host / Key，再点「保存并更新」。")
                    .font(.system(size: 12))
                    .foregroundColor(MoInkTheme.muted)
            }
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(MoInkTheme.line, lineWidth: 1))
    }

    private var planCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("底部第一行")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(MoInkTheme.muted)
            HStack {
                TextField("今日计划  无", text: $plan)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                Button("保存") { store.savePlan(plan) }
                    .buttonStyle(BorderlessButtonStyle())
                    .foregroundColor(MoInkTheme.accent)
                    .disabled(store.busy)
            }
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(MoInkTheme.line, lineWidth: 1))
    }

    private var locationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("天气定位")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(MoInkTheme.muted)
                Spacer()
                if let c = store.calendar, let lat = c.wlat, let lon = c.wlon {
                    Text(String(format: "当前 %.2f, %.2f", lat, lon))
                        .font(.system(size: 12))
                        .foregroundColor(MoInkTheme.muted)
                }
            }
            HStack(spacing: 10) {
                Button {
                    locMessage = ""
                    location.request { result in
                        DispatchQueue.main.async {
                            switch result {
                            case .success(let coord):
                                locMessage = "手机定位成功，正在写入设备…"
                                store.setLocation(lat: coord.latitude, lon: coord.longitude)
                            case .failure(let error):
                                locMessage = error.localizedDescription
                            }
                        }
                    }
                } label: {
                    HStack {
                        Image(systemName: "location.fill")
                        Text("获取手机定位")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(store.busy)

                Button("手动") { showManual = true }
                    .buttonStyle(SecondaryButtonStyle())
                    .disabled(store.busy)
            }
            if !locMessage.isEmpty {
                Text(locMessage)
                    .font(.system(size: 12))
                    .foregroundColor(MoInkTheme.muted)
            }
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(MoInkTheme.line, lineWidth: 1))
    }

    private var weatherConfigCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("和风天气")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(MoInkTheme.muted)

            if let c = store.calendar {
                Text("设备 Host：\(c.wh?.isEmpty == false ? (c.wh ?? "") : "未设置")")
                    .font(.system(size: 11))
                    .foregroundColor(MoInkTheme.muted)
                Text(c.wxcfg == 1
                     ? "Key 已配置（出于安全不回显；留空保存表示保持原 Key）"
                     : "Key 未配置，请填写后保存")
                    .font(.system(size: 11))
                    .foregroundColor(c.wxcfg == 1 ? MoInkTheme.muted : .orange)
            }

            TextField("和风 API Host，如 xxxx.qweatherapi.com", text: $weatherHost)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .keyboardType(.URL)
            SecureField("API Key（留空 = 保持原 Key）", text: $weatherKey)
                .textFieldStyle(RoundedBorderTextFieldStyle())
            HStack(spacing: 8) {
                Button("保存并更新") {
                    weatherNotice = "正在保存…"
                    let typedHost = weatherHost
                    let typedKey = weatherKey
                    store.saveWeather(host: typedHost, key: typedKey) { result in
                        DispatchQueue.main.async {
                            switch result {
                            case .success:
                                weatherKey = ""
                                weatherNotice = "已保存，设备正在更新天气"
                            case .failure(let error):
                                // 失败时保留输入，方便改完重试。
                                weatherNotice = error.localizedDescription
                            }
                        }
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(store.busy)

                Button("立即更新") { store.requestWeatherNow() }
                    .buttonStyle(SecondaryButtonStyle())
                    .disabled(store.busy)

                Button("清除") { showClearAlert = true }
                    .buttonStyle(SecondaryButtonStyle())
                    .disabled(store.busy)
            }
            if !weatherNotice.isEmpty {
                Text(weatherNotice)
                    .font(.system(size: 11))
                    .foregroundColor(store.lastError == nil ? MoInkTheme.muted : .red)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("Host 只接受 *.qweatherapi.com；Key 只写不读。只改 Key 时 Host 可留空，App 会沿用设备当前 Host。")
                .font(.system(size: 11))
                .foregroundColor(MoInkTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(MoInkTheme.line, lineWidth: 1))
    }

    private var statusCard: some View {
        Group {
            if !store.message.isEmpty {
                Text(store.message)
                    .font(.system(size: 12))
                    .foregroundColor(store.lastError == nil ? MoInkTheme.muted : .red)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, 4)
            }
        }
    }

    private var year: Int {
        if let y = store.calendar?.y, y > 2000 { return y }
        return Calendar.current.component(.year, from: Date())
    }

    private var month: Int {
        if let m = store.calendar?.m, m >= 1, m <= 12 { return m }
        return Calendar.current.component(.month, from: Date())
    }

    private var monthTitle: String {
        "\(year)年\(month)月"
    }

    private var todayText: String {
        guard let c = store.calendar, c.valid == 1,
              let y = c.today_y, y > 2000,
              let m = c.today_m, m >= 1, m <= 12,
              let d = c.today_d, d >= 1, d <= 31 else {
            return "待校时"
        }
        let wd = ["日", "一", "二", "三", "四", "五", "六"]
        let idx = c.wday ?? 0
        return "今天 " + String(format: "%04d-%02d-%02d", y, m, d) + " 周" + wd[max(0, min(idx, 6))]
    }

    private func isWeekend(_ day: Int) -> Bool {
        var cal = Calendar(identifier: .gregorian)
        cal.firstWeekday = 1
        guard let date = cal.date(from: DateComponents(year: year, month: month, day: day)) else {
            return false
        }
        let wd = cal.component(.weekday, from: date)
        return wd == 1 || wd == 7
    }

    private func isToday(_ day: Int) -> Bool {
        store.calendar?.today_y == year &&
        store.calendar?.today_m == month &&
        store.calendar?.today_d == day
    }

    @ViewBuilder
    private func dayCell(_ day: Int?) -> some View {
        if let day = day {
            Text("\(day)")
                .font(.system(size: 15, weight: isToday(day) ? .bold : .regular))
                .foregroundColor(isToday(day) ? .white : (isWeekend(day) ? .red : MoInkTheme.ink))
                .frame(maxWidth: .infinity, minHeight: 32)
                .background(isToday(day) ? MoInkTheme.accent : Color.clear)
                .cornerRadius(8)
        } else {
            Color.clear.frame(height: 32)
        }
    }

    private var monthCells: [Int?] {
        var cal = Calendar(identifier: .gregorian)
        cal.firstWeekday = 1
        guard let first = cal.date(from: DateComponents(year: year, month: month, day: 1)),
              let range = cal.range(of: .day, in: .month, for: first) else { return [] }
        let weekday = cal.component(.weekday, from: first)
        var cells: [Int?] = Array(repeating: nil, count: max(0, weekday - 1))
        cells.append(contentsOf: (1...range.count).map { Optional($0) })
        while cells.count % 7 != 0 { cells.append(nil) }
        return cells
    }

    private func syncFields() {
        if plan.isEmpty { plan = store.calendar?.plan ?? "" }
        if weatherHost.isEmpty { weatherHost = store.calendar?.wh ?? "" }
    }
}

struct ManualLocationView: View {
    @Environment(\.presentationMode) private var presentationMode
    @State private var lat: String
    @State private var lon: String
    @State private var error = ""
    let onSave: (Double, Double) -> Void

    init(lat: Double, lon: Double, onSave: @escaping (Double, Double) -> Void) {
        _lat = State(initialValue: String(format: "%.4f", lat))
        _lon = State(initialValue: String(format: "%.4f", lon))
        self.onSave = onSave
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("十进制度，纬度在前")) {
                    TextField("纬度，例如 23.68", text: $lat)
                        .keyboardType(.numbersAndPunctuation)
                    TextField("经度，例如 113.05", text: $lon)
                        .keyboardType(.numbersAndPunctuation)
                }
                if !error.isEmpty {
                    Text(error).foregroundColor(.red)
                }
            }
            .navigationTitle("手动坐标")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { presentationMode.wrappedValue.dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        guard let la = Double(lat), let lo = Double(lon),
                              la >= -90, la <= 90, lo >= -180, lo <= 180,
                              !(la == 0 && lo == 0) else {
                            error = "坐标不合法"
                            return
                        }
                        onSave(la, lo)
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
        }
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(.white)
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .background(configuration.isPressed ? MoInkTheme.accent.opacity(0.75) : MoInkTheme.accent)
            .cornerRadius(10)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .foregroundColor(MoInkTheme.ink)
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .background(configuration.isPressed ? MoInkTheme.paper : Color.white)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(MoInkTheme.line, lineWidth: 1))
            .cornerRadius(10)
    }
}
