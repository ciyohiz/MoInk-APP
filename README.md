# 墨印 MoInk iOS（TrollStore 免签）

第一版原生 App：设备连接、手机定位、日历/天气、WiFi 配网、图库、设置与 OTA。
图片编辑器与 BLE 传输按 `../docs/APP_BLE_PLAN.md` 分期补。

## 构建（没有 Mac）

1. 在 GitHub 新建一个空仓库（私有/公开都行）。
2. 把本目录 `ios_app/` 里的全部文件推到仓库根目录：
   ```bash
   cd ios_app
   git init
   git add .
   git commit -m "MoInk iOS v0.1"
   git branch -M main
   git remote add origin https://github.com/<你的账号>/<仓库>.git
   git push -u origin main
   ```
3. 打开仓库的 **Actions → Build MoInk IPA → Run workflow**。
4. 等 3–6 分钟，下载 artifact `MoInkApp-ipa`，解压得到 `MoInkApp.ipa`。
5. 用 TrollStore 打开 IPA 安装。

> workflow 用 `macos-15-intel` + XcodeGen + `CODE_SIGNING_ALLOWED=NO` 出未签名 IPA（已在 ciyohiz/MoInk-APP 验证构建通过：https://github.com/ciyohiz/MoInk-APP/actions/runs/47596891876）。
> TrollStore 直接装；若安装器要求签名，再在 Mac 上用 `ldid -S` 重签。

## 首次使用

1. 手机先连设备热点 `MoInk-XXXX`，或和设备在同一路由器。
2. 打开 App → 设置 → 设备地址：
   - 设备热点：`192.168.4.1`
   - 同一路由器：设备 STA IP（例如 `192.168.10.247`）
   首次连接会弹「本地网络」权限，必须允许。
3. 回「设备」页点刷新，能看到 `R1.8.1` 即连接成功。
4. 「日历」页点「获取手机定位」，允许定位；App 会调用
   `POST /api/calendar?action=wxloc&lat=&lon=`，天气随后按新坐标更新。
5. 「设置」页可选 `.bin` 固件走 `/api/upload` OTA。

## 真机验收（建议顺序）

1. **连接**：设备页显示 `R1.8.1`、IP、信号、图库张数。
2. **定位**：日历页点「获取手机定位」，允许定位；看「当前」坐标是否变化。
   再用电脑访问 `http://<设备IP>/api/calendar`，确认 `wlat/wlon` 已更新、`wxst=2`。
3. **天气**：点「立即更新」，设备屏底部天气应在 30 秒内刷新。
4. **WiFi 配网**：设置 → WiFi 配网 → 扫描 → 选家里 WiFi → 填密码保存；
   设备重连后 IP 可能变化，回设置改地址。
5. **图库**：看到 3 张缩略图；点「显示」会整屏刷新约 18.5 秒；删除只清槽位。
6. **OTA**：选 `flash_kit/` 里的有效 `.bin` 上传；设备重启后回设备页看版本号。

## 当前能力
- ✅ WiFi HTTP：`/api/info`、`/api/calendar`、`/api/net`、`/api/scan`、`/api/carousel/*`、`/api/upload`、`/api/reboot`、`/api/factory`
- ✅ 原生 CoreLocation：不受网页 HTTP secure-context 限制
- ✅ 日历/天气/计划/和风 Host/Key
- ✅ WiFi 配网：扫描、添加/更新、删除、查看联网状态
- ✅ 图库：缩略图、切图、删除、当前槽标记
- ✅ 手动坐标（定位不准时）
- ✅ OTA 选文件上传
- ⏳ BLE 直连（第二阶段，固件要改分区）
- ⏳ 原生图片编辑器（第三阶段）

## 注意

- iOS 14–16.x；iOS 17.0.1 以上 TrollStore 通常装不了。
- App 目前只走 WiFi HTTP；手机不在同一网络时还不能控制设备，等 BLE 阶段。
- `Info.plist` 开了 `NSAllowsArbitraryLoads`，因为设备是局域网 HTTP；
  只连自己的设备，不要拿这个配置上架 App Store。


