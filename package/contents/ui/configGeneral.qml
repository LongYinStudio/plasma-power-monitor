import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: configRoot

    property alias cfg_updateInterval: intervalSpin.value
    property string cfg_cpuSource
    property string cfg_systemSource
    property alias cfg_showCpu: showCpuCheck.checked
    property alias cfg_showGpu: showGpuCheck.checked
    property alias cfg_showSystem: showSystemCheck.checked
    property alias cfg_showBatteryPercent: showBatteryCheck.checked
    property alias cfg_showMemory: showMemoryCheck.checked
    property alias cfg_showBackground: showBgCheck.checked
    property alias cfg_fontSizePercent: fontScaleSpin.value
    property alias cfg_itemSpacing: spacingSpin.value

    Kirigami.FormLayout {
        QQC2.SpinBox {
            id: intervalSpin
            Kirigami.FormData.label: "刷新间隔 (毫秒):"
            from: 500
            to: 10000
            stepSize: 500
        }

        QQC2.ComboBox {
            id: cpuSourceCombo
            Kirigami.FormData.label: "CPU 功耗来源:"
            textRole: "text"
            valueRole: "value"
            model: [
                { text: "CPU 核心 (RAPL core)", value: "core" },
                { text: "CPU 封装 (RAPL package-0)", value: "package" }
            ]
            currentIndex: configRoot.cfg_cpuSource === "package" ? 1 : 0
            onActivated: configRoot.cfg_cpuSource = currentValue
        }

        QQC2.ComboBox {
            id: systemSourceCombo
            Kirigami.FormData.label: "整机功耗来源:"
            textRole: "text"
            valueRole: "value"
            model: [
                { text: "自动 (放电看电池，插电看 PSys)", value: "auto" },
                { text: "仅电池功耗 (BAT power_now)", value: "battery" },
                { text: "仅平台功耗 (RAPL psys)", value: "psys" }
            ]
            currentIndex: {
                if (configRoot.cfg_systemSource === "battery") return 1;
                if (configRoot.cfg_systemSource === "psys") return 2;
                return 0;
            }
            onActivated: configRoot.cfg_systemSource = currentValue
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "显示项目"
        }

        QQC2.CheckBox {
            id: showCpuCheck
            text: "显示 CPU 功耗"
        }

        QQC2.CheckBox {
            id: showGpuCheck
            text: "显示 核显功耗"
        }

        QQC2.CheckBox {
            id: showSystemCheck
            text: "显示 整机功耗"
        }

        QQC2.CheckBox {
            id: showBatteryCheck
            text: "在整机功耗旁显示电池百分比"
            enabled: showSystemCheck.checked
        }

        QQC2.CheckBox {
            id: showMemoryCheck
            text: "显示 内存占用百分比"
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "外观"
        }

        QQC2.SpinBox {
            id: fontScaleSpin
            Kirigami.FormData.label: "字体大小 (%):"
            from: 80
            to: 150
            stepSize: 5
            textFromValue: function(value) { return value + "%"; }
            valueFromText: function(text) { return parseInt(text, 10) || 100; }
        }

        QQC2.SpinBox {
            id: spacingSpin
            Kirigami.FormData.label: "项目间距 (px):"
            from: 4
            to: 32
            stepSize: 2
        }

        QQC2.CheckBox {
            id: showBgCheck
            text: "显示面板背景框"
        }
    }
}
