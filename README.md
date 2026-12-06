# 墨印 MoInk iOS（TrollStore 免签）

原生 App，当前 **v0.3.0 (5)**：设备连接、手机定位、日历/天气、WiFi 配网、图库、OTA、
BLE 直连双通道，以及 **P3 图片编辑器**（相册选图、552×768 构图、四色量化/抖动、
WiFi 上屏与存图库）。后续阶段见 `../docs/APP_BLE_PLAN.md`。

## 构建（没有 Mac）

1. 在 GitHub 新建一个空仓库（私有/公开都行）。
2. 把本目录 `ios_app/` 里的全部文件推到仓库根目录：
   ```bash
   cd ios_app
   git init
   git add .
   git commit -m "MoInk iOS v0.3.0"
   git branch -M main
   git remote add origin https://github.com/<你的账号>/<仓库>.git
   git push -u origin main
   ```
3. 打开仓库的 **Actions → Build MoInk IPA → Run workflow**。
4. 等 3–6 分钟，下载 artifact `MoInkApp-ipa`，解压得到 `MoInkApp.ipa`。
5. 用 TrollStore 打开 IPA 安装。

> workflow 用 `macos-15-intel` + XcodeGen + `CODE_SIGNING_ALLOWED=NO` 出未签名 IPA。
> 最近验证：`ciyohiz/MoInk-APP` run `47613135485` success（commit `6b496e9`）。
> TrollStore 直接装；若安装器要求签名，再在 Mac 上用 `ldid -S` 重签。

## 首次使用

1. 手机先连设备热点 `MoInk-XXXX`，或和设备在同一路由器。
2. 打开 App → 设置 → 设备地址：
   - 设备热点：`192.168.4.1`
   - 同一路由器：设备 STA IP（例如 `192.168.10.247`）
   首次连接会弹「本地网络」权限，必须允许。
3. 回「设备」页点刷新，看到 `R2.0.0` 即连接成功。
4. 「日历」页点「获取手机定位」，允许定位；App 会调用
   `POST /api/calendar?action=wxloc&lat=&lon=`，天气随后按新坐标更新。
5. 「设置」页可选 `.bin` 固件走 `/api/upload` OTA。

## 图片编辑器（v0.3）

1. 「编辑」→ 打开相册选一张图；照片进入 552×768 竖屏画布，默认填满。
2. 拖动平移、双指缩放；可左/右转 90°、水平翻转、重置构图。
3. 选风格（自然暖调 / 纯灰度 / 原色直出）和抖动（Floyd / Atkinson / Bayer / 不抖动），
   调强度；预览自动更新。
4. 「上屏预览」走 WiFi `/api/frame`，只刷屏不占图库；约 20 秒。
5. 「存入图库」走 `POST /api/frame?save=1&noshow=1`，之后到图库页点「显示」。
6. 蓝牙通道只支持上屏；存图库和 OTA 仍走 WiFi。

## 真机验收（建议顺序）

1. **连接**：设备页显示 `R2.0.0`、IP、信号、图库张数；可切 BLE 扫描/连接。
2. **定位**：日历页点「获取手机定位」，允许定位；看「当前」坐标是否变化。
3. **天气**：点「立即更新」，设备屏底部天气应在 30 秒内刷新。
4. **WiFi 配网**：设置 → WiFi 配网 → 扫描 → 选家里 WiFi → 填密码保存；
   App 会自动打开 `net_on`，设备重连后 IP 可能变化，回设置改地址。
5. **图片**：选一张有红/黄元素的照片 → 上屏；确认方向与四色预览一致；
   再存入图库，确认图库出现缩略图、点显示能上屏。
6. **OTA**：选 `flash_kit/` 里的有效 `.bin` 上传；设备重启后回设备页看版本号。

## 当前能力

- ✅ WiFi HTTP：`/api/info`、`/api/calendar`、`/api/net`、`/api/scan`、`/api/carousel/*`、`/api/frame`、`/api/upload`、`/api/reboot`、`/api/factory`
- ✅ BLE：扫描/连接、info/calendar/location/settings、命令分片、帧上屏
- ✅ 原生 CoreLocation：不受网页 HTTP secure-context 限制
- ✅ 日历/天气/计划/和风 Host/Key
- ✅ WiFi 配网：扫描、添加/更新、删除、查看联网状态
- ✅ 图库：缩略图、切图、删除、当前槽标记；支持固件现算的 `fmt=1` 2bpp 缩略
- ✅ OTA 选文件上传
- ✅ P3 图片编辑器第一阶段：选图、构图、四色量化/抖动、上屏、存图库
- ⏳ P3 第二阶段：亮度/对比度/饱和度/滤镜、自由裁剪比例
- ⏳ P4：文字、贴纸、模板、便签

## 注意

- iOS 14–16.x；iOS 17.0.1 以上 TrollStore 通常装不了。
- BLE 大文件（固件 OTA、`save=1` 帧保存）仍不可靠；图片保存/固件升级优先 WiFi。
- `Info.plist` 开了 `NSAllowsArbitraryLoads`，因为设备是局域网 HTTP；
  只连自己的设备，不要拿这个配置上架 App Store。

