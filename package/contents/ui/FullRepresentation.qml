import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

PlasmaExtras.Representation {
    id: fullRoot

    Layout.minimumWidth: Kirigami.Units.gridUnit * 16
    Layout.minimumHeight: Kirigami.Units.gridUnit * 13
    Layout.preferredWidth: Kirigami.Units.gridUnit * 18
    Layout.preferredHeight: mainCol.implicitHeight + Kirigami.Units.largeSpacing * 3

    header: PlasmaExtras.PlasmoidHeading {
        RowLayout {
            anchors.fill: parent

            Kirigami.Heading {
                level: 3
                text: "功耗与内存详情"
                Layout.fillWidth: true
            }

            PlasmaComponents.ToolButton {
                icon.name: "view-refresh"
                onClicked: root.refreshNow()
                PlasmaComponents.ToolTip {
                    text: "立即刷新"
                }
            }

            PlasmaComponents.ToolButton {
                icon.name: "configure"
                onClicked: Plasmoid.internalAction("configure").trigger()
                PlasmaComponents.ToolTip {
                    text: "插件设置"
                }
            }
        }
    }

    component DetailRow: RowLayout {
        id: detailRow
        property string labelText: ""
        property string valueText: ""
        property string subText: ""

        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        PlasmaComponents.Label {
            text: detailRow.labelText
            opacity: 0.72
            Layout.fillWidth: true
        }

        PlasmaComponents.Label {
            visible: detailRow.subText.length > 0
            text: detailRow.subText
            opacity: 0.6
            font.pixelSize: Kirigami.Theme.smallFont.pixelSize
        }

        PlasmaComponents.Label {
            text: detailRow.valueText
            font.weight: Font.DemiBold
            font.features: ({ "tnum": 1 })
        }
    }

    ColumnLayout {
        id: mainCol
        anchors {
            fill: parent
            margins: Kirigami.Units.largeSpacing
        }
        spacing: Kirigami.Units.smallSpacing * 1.5

        DetailRow {
            labelText: "CPU 核心功耗 (RAPL core)"
            valueText: root.formatWatts(root.cpuCorePowerW)
        }

        DetailRow {
            labelText: "CPU 封装功耗 (RAPL package)"
            valueText: root.formatWatts(root.cpuPkgPowerW)
        }

        DetailRow {
            labelText: "核显功耗 (RAPL uncore)"
            valueText: root.formatWatts(root.gpuPowerW)
        }

        Kirigami.Separator {
            Layout.fillWidth: true
        }

        DetailRow {
            labelText: "整机功耗"
            subText: "来源: " + root.systemSourceLabel
            valueText: root.formatWatts(root.systemPowerW)
        }

        DetailRow {
            visible: root.psysPowerW >= 0
            labelText: "平台功耗 (PSys)"
            valueText: root.formatWatts(root.psysPowerW)
        }

        DetailRow {
            visible: root.hasBattery
            labelText: "电池状态"
            subText: root.translateBatteryStatus(root.batteryStatus)
            valueText: root.batteryPercent >= 0 ? (root.batteryPercent + "%") : "--%"
        }

        Kirigami.Separator {
            Layout.fillWidth: true
        }

        DetailRow {
            labelText: "内存占用"
            subText: root.memTotalGiB > 0
                ? (root.memUsedGiB.toFixed(1) + " / " + root.memTotalGiB.toFixed(1) + " GiB")
                : ""
            valueText: root.memPercent >= 0 ? (root.memPercent + "%") : "--%"
        }

        Item {
            Layout.fillHeight: true
        }
    }
}
