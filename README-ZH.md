# 虚拟定位（免费 Apple ID 自签版）

在 iPhone 本机设置虚拟定位，不需要越狱，日常使用不需要连电脑。每次只需虚拟定位一会儿的场景（选点 → 设置 → 用完 Clear 恢复）就是为它准备的。

本项目基于开源项目 [LocSim](https://github.com/Rockykln/locsim)（MIT 许可）改造，底层设备通信使用 [idevice](https://github.com/jkcoxson/idevice)（MIT 许可）。上游的 TestFlight 名额已满、且自带 VPN 扩展需要付费开发者账号签名，所以这个版本做了三处关键改动，让它能用**免费 Apple ID** 自签安装：

1. **去掉内置 VPN 扩展**：改用外部 App 提供的本地回环隧道（见下文 Clash Mi / WireGuard），本 App 只在设置定位前探活一次 `10.7.0.1` 是否可达。
2. **去掉 App Group / iCloud / Widget / Live Activity**：这些权限免费账号都签不了。收藏、最近地点改为仅存本机。
3. **未签名 IPA + SideStore 签名**：用 GitHub Actions 云端编译，你的免费 Apple ID 在手机上完成签名。

## 原理

```
虚拟定位 App ──TCP──▶ 10.7.0.1 ──外部回环隧道──▶ 本机 remotepairingd
                                                    │ RPPairing + RemoteXPC
                                                    ▼
                                      com.apple.instruments.dtservicehub
                                      (DVT LocationSimulation)
```

和爱思助手、Xcode 的 Simulate Location 是同一条苹果开发者通道：开启开发者模式 + 导入一次性配对文件后，App 通过本地回环隧道连到手机自己的开发者服务，调用模拟定位接口，系统定位服务（CoreLocation）便对外报告你选的坐标。连接断开、点 Clear 或关闭 App 后恢复真实位置。它改不了 IP 归属地、Wi-Fi、基站等其他信号，严格的 App 仍可能交叉验证出异常。

## 安装总览（只做一次，约 20 分钟）

需要准备：一台 Windows 电脑、数据线、免费 Apple ID、一个免费 GitHub 账号。

### 第 1 步：在 GitHub 上编译 IPA

1. 注册并登录 [GitHub](https://github.com)（免费）。
2. 新建一个**公开**仓库（公开仓库的 macOS 编译分钟数免费），把本项目全部文件上传上去（网页上 Add file → Upload files，或用 Git 推送）。
3. 打开仓库的 **Actions** 页，点 **Build unsigned IPA** → **Run workflow**。
4. 等几分钟构建完成，在该次运行页面底部下载 Artifact，解压得到 `VirtualLocation-unsigned.ipa`。
5. 把 IPA 传到 iPhone 上（存到「文件」App 里即可）。

### 第 2 步：Windows 上安装 SideStore（一次性）

SideStore 是装在手机上的自签工具，之后安装和每 7 天续签都在手机上完成，不再需要电脑。

1. Windows 上先装好 Apple Devices 应用（微软商店）或 iTunes（苹果官网），这是苹果设备驱动。
2. 从官方站点 [iloader.app](https://iloader.app) 下载 iloader（只从官方来源下，不要用其他网站转发的版本）。
3. 数据线连接 iPhone，解锁，弹出「信任此电脑」时点信任并输入锁屏密码。
4. 打开 iloader，用你的免费 Apple ID 登录（建议用一个专门自签的小号，不要用主力账号；密码只在 iloader 里输入，不要发给任何人）。
5. 在 iloader 里选择安装 SideStore，等手机桌面出现 SideStore 图标。
6. iPhone 上打开「设置 → 通用 → VPN 与设备管理」，信任你的 Apple ID。
7. 打开「设置 → 隐私与安全性 → 开发者模式」，按提示重启并确认开启。（开关找不到时，先连着电脑打开 iloader 再回设置里看。）

### 第 3 步：安装回环隧道 App 并导入配置

本 App 不内置 VPN，需要另一个 App 把 `10.7.0.1` 的流量回环到手机自身。任选其一：

- **Clash Mi**（推荐）：App Store 安装后，在 Clash Mi 里点 + → 添加配置链接，粘贴
  `https://iamgasgass.github.io/iLoaderX/Loopback.yaml`，命名为 Loopback 并添加；使用时选中该配置并开启 VPN。
- **WireGuard**：App Store 安装后导入 Loopback 配置文件（`Loopback.conf`，见 sideinstaller.net/loopback），使用时开启名为 Loopback 的隧道。注意 WireGuard 不在中国大陆区 App Store 上架。

这个隧道只处理 `10.7.0.1` 一个地址，不会把你的上网流量发到任何服务器。但 iOS 同时只能开一个 VPN：开回环隧道时，其他 VPN 会被关掉，用完切回去即可。SideStore 续签时也要开着它。

### 第 4 步：用 SideStore 安装虚拟定位 App

1. iPhone 连上 Wi-Fi，开启第 3 步的回环隧道。
2. 打开 SideStore，用同一个免费 Apple ID 登录；先在 My Apps 里把 SideStore 自己续签一次（点它旁边的天数），确认续签能成功。
3. 在 SideStore 里点 +，选择「文件」里的 `VirtualLocation-unsigned.ipa` 安装。
4. 桌面出现「虚拟定位」图标后打开一次。

### 第 5 步：生成并导入配对文件（一次性）

配对文件相当于这台 iPhone 的连接凭据，**不要上传网盘、不要发给任何人**，导入后把电脑上那份删掉。

1. Windows 上保持数据线连接，在 Apple Devices 里选中 iPhone →「通用」→ 勾选「在 Wi-Fi 上显示此 iPhone」→「应用」。
2. 从官方仓库 [jkcoxson/idevice_pair](https://github.com/jkcoxson/idevice_pair) 的 Releases 下载 Windows 版 idevice_pair（只从官方仓库下）。
3. 打开 idevice_pair，选中你的 iPhone，配对类型选 **Remote pairing**（不要选 Lockdown，iOS 17.4–26 需要 RPPairing），点 Create，再点 Validate 显示 Works 后 Save to file 保存。
4. 把保存的文件传到手机「文件」App（数据线文件共享或局域网本地传输，不要用网盘/邮箱）。
5. 打开「虚拟定位」，按欢迎页第 4 步导入配对文件；或在设置 → Pairing 里导入。
6. 导入后删掉电脑上和「文件」里的配对文件副本（App 内已保存）。

## 日常使用

1. iPhone 连上任意 Wi-Fi（不需要和电脑同一网络）。
2. 开启回环隧道（Clash Mi 选 Loopback 配置并打开 VPN，或 WireGuard 打开 Loopback）。
3. 打开「虚拟定位」，长按地图选点、搜索地点或输入经纬度，点 Set Location。第一次可能提示下载约 16 MB 开发者磁盘镜像，允许即可；本地网络、定位权限也都允许。
4. 打开地图确认蓝点已到目标地点，再去用目标 App。让「虚拟定位」留在后台，不要上滑杀掉。
5. 用完点 **Clear** 恢复真实位置。连接保持期间切到蜂窝数据也能继续改位置；但 Clear 或关闭 App 后，下次再开需要先连一次 Wi-Fi 并确认回环隧道开着。

注意坐标系：本 App 使用 WGS-84 坐标。从高德/百度地图复制的坐标是 GCJ-02/BD-09，直接填会偏几百米；在国内选点时优先用 App 内地图长按选点，并以地图蓝点实际落点为准微调。

## 每 7 天续签（免费 Apple ID 的限制）

- 免费签名有效期 7 天，**可无限次续签**，数据和配对文件不丢。建议每 5–6 天续一次，别拖到最后一天。
- 续签方法：连 Wi-Fi → 开回环隧道 → 打开 SideStore → My Apps → Refresh All（虚拟定位和 SideStore 会一起续）。
- 免费账号同时最多装 3 个自签 App，SideStore 占 1 个、虚拟定位占 1 个，还剩 1 个名额。Clash Mi / WireGuard 是 App Store 应用，不占名额。
- 如果忘了续超过 7 天：App 打不开。SideStore 还能打开就直接在里面续签恢复；如果 SideStore 也过期了，需要接一次 Windows 电脑用 iloader 把 SideStore 重装回去，再续签。

## 什么时候需要重新配对

手机重启不用。只有 iOS 大版本升级后配对失效、重置「定位与隐私」、清除受信任电脑或抹掉手机时，才需要按第 5 步重新生成一次配对文件。

## 常见问题

- **提示回环隧道不可达**：先确认连了 Wi-Fi、回环隧道开着（状态栏有 VPN 图标），且没有其他 VPN 抢占。再试一次 Set Location。
- **配对被拒绝**：多半是配对文件类型选错（选成了 Lockdown）或已失效，重新用 idevice_pair 生成 Remote pairing 文件再导入。
- **地图蓝点没动**：确认开发者模式开着、配对文件已导入、回环隧道开着；杀掉「虚拟定位」重开再试。
- **续签失败**：确认回环隧道开着、SideStore 里 Apple ID 还是登录状态、Wi-Fi 可用；把回环隧道关掉重开再试。

## 许可与致谢

- 本项目基于 [LocSim](https://github.com/Rockykln/locsim)，MIT 许可，见 `LICENSE`。
- 设备通信库 [idevice](https://github.com/jkcoxson/idevice)，MIT 许可，见 `THIRD_PARTY_LICENSES.md` 与 `THIRD_PARTY_NOTICES.md`。
- 仅在你自己拥有并控制的设备上使用；模拟定位可能违反某些 App 的服务条款，后果自负。
