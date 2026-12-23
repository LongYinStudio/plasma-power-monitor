# Plasma Power & Memory Monitor (`org.local.powermonitor`)

适用于 KDE Plasma 6 的紧凑型面板功耗与内存监控插件，可在面板内实时显示 CPU、核显、整机功耗、电池百分比与内存占用。

## 数据来源

- **CPU**：读取 `/sys/class/powercap/intel-rapl:*`（默认 `core` 核心功耗，可在设置中切换为 `package-0` 封装功耗）。
- **核显**：读取 RAPL `uncore` 域，若无则回退至 `/sys/class/drm/card*/device/hwmon/hwmon*/power1_*`。
- **整机**：默认自动切换（电池放电时读取 `/sys/class/power_supply/BAT*/power_now` 真实整机放电功耗，插电时读取 RAPL `psys` 平台功耗），也可在设置中固定来源。
- **电量百分比**：读取 `/sys/class/power_supply/BAT*/capacity`。
- **内存占用**：读取 `/proc/meminfo` 的 `(MemTotal - MemAvailable) / MemTotal`。

## 安装与卸载

### 方式一：源码安装

```bash
./install.sh
./uninstall.sh
```

### 方式二：通过 `.plasmoid` 安装包

从 [Releases](../../releases) 下载最新的 `plasma-power-monitor-v*.plasmoid`，然后执行：

```bash
kpackagetool6 -t Plasma/Applet -i plasma-power-monitor-v*.plasmoid
# 若已安装旧版本需升级：
kpackagetool6 -t Plasma/Applet -u plasma-power-monitor-v*.plasmoid
```

安装后在面板右键 -> **添加或管理部件** -> 搜索 **功耗与内存监视器**（或 `Power & Memory Monitor`）拖入顶部面板即可。点击面板文字可展开详细功耗面板。

## 发布构建

推送 `v*` 标签会自动触发 GitHub Actions 打包并发布 `.plasmoid` 到 Release：

```bash
git tag v1.0.0
git push origin v1.0.0
```
