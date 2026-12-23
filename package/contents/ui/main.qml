import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as Plasma5Support

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: Plasmoid.configuration.showBackground
        ? PlasmaCore.Types.DefaultBackground
        : PlasmaCore.Types.NoBackground

    preferredRepresentation: Plasmoid.formFactor === PlasmaCore.Types.Planar
        ? fullRepresentation
        : compactRepresentation

    compactRepresentation: CompactRepresentation {}
    fullRepresentation: FullRepresentation {}

    // Live formatted values
    property real cpuCorePowerW: -1
    property real cpuPkgPowerW: -1
    property real gpuPowerW: -1
    property real psysPowerW: -1
    property real batPowerW: -1

    readonly property real cpuPowerW: {
        if (Plasmoid.configuration.cpuSource === "package") {
            return cpuPkgPowerW >= 0 ? cpuPkgPowerW : cpuCorePowerW;
        }
        return cpuCorePowerW >= 0 ? cpuCorePowerW : cpuPkgPowerW;
    }

    readonly property real systemPowerW: {
        const mode = Plasmoid.configuration.systemSource;
        if (mode === "battery") {
            return batPowerW;
        }
        if (mode === "psys") {
            return psysPowerW >= 0 ? psysPowerW : cpuPkgPowerW;
        }
        // auto: use true battery discharge power when discharging, otherwise PSys
        if (batteryStatus === "Discharging" && batPowerW > 0) {
            return batPowerW;
        }
        if (psysPowerW >= 0) {
            return psysPowerW;
        }
        if (batPowerW > 0) {
            return batPowerW;
        }
        return cpuPkgPowerW;
    }

    readonly property string systemSourceLabel: {
        const mode = Plasmoid.configuration.systemSource;
        if (mode === "battery" || (mode === "auto" && batteryStatus === "Discharging" && batPowerW > 0)) {
            return "电池";
        }
        if (psysPowerW >= 0) {
            return "PSys";
        }
        if (batPowerW > 0) {
            return "电池";
        }
        return "封装";
    }

    property int batteryPercent: -1
    property string batteryStatus: ""
    property bool hasBattery: false
    property int acOnline: -1

    property int memPercent: -1
    property real memUsedGiB: 0
    property real memTotalGiB: 0

    property bool hasFirstDelta: false

    // Previous RAPL sample state
    property real prevTsNs: 0
    property real prevCoreUj: -1
    property real prevPkgUj: -1
    property real prevGpuUj: -1
    property real prevPsysUj: -1

    readonly property string scriptPath: decodeURIComponent(
        Qt.resolvedUrl("../scripts/read_stats.sh").toString().replace(/^file:\/\//, "")
    )
    readonly property string readerCommand: "sh '" + scriptPath.replace(/'/g, "'\\''") + "'"

    Plasmoid.title: "功耗与内存监视器"
    toolTipMainText: "系统功耗与内存"
    toolTipSubText: {
        const lines = [];
        if (cpuPowerW >= 0) {
            lines.push("CPU: " + formatWatts(cpuPowerW));
        }
        if (gpuPowerW >= 0) {
            lines.push("核显: " + formatWatts(gpuPowerW));
        }
        if (systemPowerW >= 0) {
            lines.push("整机 (" + systemSourceLabel + "): " + formatWatts(systemPowerW));
        }
        if (hasBattery && batteryPercent >= 0) {
            lines.push("电池: " + batteryPercent + "% (" + translateBatteryStatus(batteryStatus) + ")");
        }
        if (memPercent >= 0) {
            lines.push("内存: " + memPercent + "% (" + memUsedGiB.toFixed(1) + " / " + memTotalGiB.toFixed(1) + " GiB)");
        }
        return lines.join("\n");
    }

    function formatWatts(w) {
        if (w < 0 || isNaN(w)) {
            return "-- W";
        }
        if (w >= 100) {
            return Math.round(w) + " W";
        }
        return w.toFixed(1) + " W";
    }

    function translateBatteryStatus(status) {
        switch (status) {
        case "Charging":
            return "充电中";
        case "Discharging":
            return "放电中";
        case "Full":
            return "已充满";
        case "Not charging":
            return "未充电";
        default:
            return status || "未知";
        }
    }

    function parseRaplPair(raw) {
        if (!raw) {
            return { val: -1, max: -1 };
        }
        const parts = raw.split(":");
        const val = parseFloat(parts[0]);
        const max = parts.length > 1 ? parseFloat(parts[1]) : -1;
        return {
            val: isNaN(val) ? -1 : val,
            max: isNaN(max) ? -1 : max
        };
    }

    function computeDeltaWatts(curr, prev, maxRange, dtSec) {
        if (curr < 0 || prev < 0 || dtSec <= 0) {
            return -1;
        }
        let deltaUj = curr - prev;
        if (deltaUj < 0) {
            if (maxRange > 0) {
                deltaUj = (maxRange - prev) + curr;
            } else {
                return -1;
            }
        }
        const watts = (deltaUj / 1e6) / dtSec;
        // Sanity cap to reject clock-step artifacts
        if (!isFinite(watts) || watts < 0 || watts > 500) {
            return -1;
        }
        return watts;
    }

    function processOutput(stdout) {
        if (!stdout) {
            return;
        }
        const map = {};
        const lines = stdout.trim().split("\n");
        for (let i = 0; i < lines.length; i++) {
            const idx = lines[i].indexOf("=");
            if (idx > 0) {
                const k = lines[i].slice(0, idx);
                const v = lines[i].slice(idx + 1);
                map[k] = v;
            }
        }

        const tsNs = parseFloat(map["ts"]);
        const dtSec = (prevTsNs > 0 && !isNaN(tsNs) && tsNs > prevTsNs)
            ? (tsNs - prevTsNs) / 1e9
            : -1;

        const core = parseRaplPair(map["core"]);
        const pkg = parseRaplPair(map["pkg"]);
        const gpu = parseRaplPair(map["gpu"]);
        const psys = parseRaplPair(map["psys"]);

        if (dtSec > 0) {
            const coreW = computeDeltaWatts(core.val, prevCoreUj, core.max, dtSec);
            if (coreW >= 0) cpuCorePowerW = coreW;

            const pkgW = computeDeltaWatts(pkg.val, prevPkgUj, pkg.max, dtSec);
            if (pkgW >= 0) cpuPkgPowerW = pkgW;

            const gpuW = computeDeltaWatts(gpu.val, prevGpuUj, gpu.max, dtSec);
            if (gpuW >= 0) gpuPowerW = gpuW;

            const psysW = computeDeltaWatts(psys.val, prevPsysUj, psys.max, dtSec);
            if (psysW >= 0) psysPowerW = psysW;

            hasFirstDelta = true;
        }

        if (!isNaN(tsNs)) prevTsNs = tsNs;
        if (core.val >= 0) prevCoreUj = core.val;
        if (pkg.val >= 0) prevPkgUj = pkg.val;
        if (gpu.val >= 0) prevGpuUj = gpu.val;
        if (psys.val >= 0) prevPsysUj = psys.val;

        // Fallback to DRM hwmon instantaneous power if RAPL uncore is unavailable
        if (gpu.val < 0 && map["gpu_uw"]) {
            const gpuUw = parseFloat(map["gpu_uw"]);
            if (!isNaN(gpuUw) && gpuUw >= 0) {
                gpuPowerW = gpuUw / 1e6;
            }
        }

        // Battery info
        if (map["bat_cap"] !== undefined && map["bat_cap"] !== "") {
            const cap = parseInt(map["bat_cap"], 10);
            if (!isNaN(cap)) {
                batteryPercent = cap;
                hasBattery = true;
            }
        } else {
            hasBattery = false;
            batteryPercent = -1;
        }
        batteryStatus = map["bat_status"] || "";

        if (map["bat_uw"] !== undefined && map["bat_uw"] !== "") {
            const buw = parseFloat(map["bat_uw"]);
            if (!isNaN(buw) && buw >= 0) {
                batPowerW = buw / 1e6;
            }
        } else {
            batPowerW = -1;
        }

        if (map["ac_online"] !== undefined && map["ac_online"] !== "") {
            const ac = parseInt(map["ac_online"], 10);
            acOnline = isNaN(ac) ? -1 : ac;
        }

        // Memory info (/proc/meminfo in KiB)
        if (map["mem"]) {
            const memParts = map["mem"].trim().split(/\s+/);
            if (memParts.length >= 2) {
                const totalKb = parseFloat(memParts[0]);
                const availKb = parseFloat(memParts[1]);
                if (!isNaN(totalKb) && totalKb > 0 && !isNaN(availKb)) {
                    const usedKb = Math.max(0, totalKb - availKb);
                    memPercent = Math.round((usedKb / totalKb) * 100);
                    memTotalGiB = totalKb / (1024 * 1024);
                    memUsedGiB = usedKb / (1024 * 1024);
                }
            }
        }
    }

    property bool queryPending: false

    function refreshNow() {
        if (queryPending) {
            return;
        }
        queryPending = true;
        dataSource.disconnectSource(readerCommand);
        dataSource.connectSource(readerCommand);
    }

    Plasma5Support.DataSource {
        id: dataSource
        engine: "executable"
        interval: 0

        onNewData: function(sourceName, data) {
            root.queryPending = false;
            disconnectSource(sourceName);
            if (data && data["stdout"]) {
                root.processOutput(data["stdout"]);
            }
        }
    }

    Timer {
        id: pollTimer
        interval: root.hasFirstDelta
            ? Math.max(500, Plasmoid.configuration.updateInterval)
            : 450
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.refreshNow()
    }
}
