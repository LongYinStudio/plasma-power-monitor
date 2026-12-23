import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

Item {
    id: compactRoot

    readonly property bool isVertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property int horizontalPadding: Kirigami.Units.smallSpacing
    readonly property int verticalPadding: Math.round(Kirigami.Units.smallSpacing / 2)

    readonly property real basePixelSize: Math.max(
        10,
        Math.round(Kirigami.Theme.defaultFont.pixelSize * (Plasmoid.configuration.fontSizePercent / 100.0))
    )
    readonly property real labelPixelSize: Math.max(9, Math.round(basePixelSize * 0.94))

    readonly property color valueColor: Kirigami.Theme.textColor
    readonly property color mutedColor: Qt.rgba(
        Kirigami.Theme.textColor.r,
        Kirigami.Theme.textColor.g,
        Kirigami.Theme.textColor.b,
        0.65
    )

    Layout.fillWidth: isVertical
    Layout.fillHeight: !isVertical

    Layout.minimumWidth: isVertical ? -1 : contentLayout.implicitWidth + horizontalPadding * 2
    Layout.preferredWidth: isVertical ? -1 : Layout.minimumWidth
    Layout.maximumWidth: isVertical ? Infinity : Layout.minimumWidth

    Layout.minimumHeight: isVertical ? contentLayout.implicitHeight + verticalPadding * 2 : -1
    Layout.preferredHeight: isVertical ? Layout.minimumHeight : -1
    Layout.maximumHeight: isVertical ? Layout.minimumHeight : Infinity

    component MetricItem: RowLayout {
        id: metricItem
        property string labelText: ""
        property string valueText: ""
        property string extraText: ""

        spacing: Math.max(3, Math.round(Kirigami.Units.smallSpacing * 0.9))

        PlasmaComponents.Label {
            text: metricItem.labelText
            color: compactRoot.mutedColor
            font.pixelSize: compactRoot.labelPixelSize
            font.weight: Font.Normal
            renderType: Text.NativeRendering
            Layout.alignment: Qt.AlignBaseline
        }

        PlasmaComponents.Label {
            text: metricItem.valueText
            color: compactRoot.valueColor
            font.pixelSize: compactRoot.basePixelSize
            font.weight: Font.Medium
            font.features: ({ "tnum": 1 })
            renderType: Text.NativeRendering
            Layout.alignment: Qt.AlignBaseline
        }

        PlasmaComponents.Label {
            visible: metricItem.extraText.length > 0
            text: metricItem.extraText
            color: compactRoot.mutedColor
            font.pixelSize: compactRoot.labelPixelSize
            font.weight: Font.Normal
            font.features: ({ "tnum": 1 })
            renderType: Text.NativeRendering
            Layout.alignment: Qt.AlignBaseline
        }
    }

    GridLayout {
        id: contentLayout
        anchors.centerIn: parent

        flow: GridLayout.LeftToRight
        columns: compactRoot.isVertical ? 1 : 4
        rowSpacing: Math.max(2, Math.round(Kirigami.Units.smallSpacing / 2))
        columnSpacing: Math.max(4, Plasmoid.configuration.itemSpacing)

        MetricItem {
            visible: Plasmoid.configuration.showCpu
            labelText: "CPU"
            valueText: root.formatWatts(root.cpuPowerW)
            Layout.alignment: compactRoot.isVertical ? Qt.AlignHCenter : Qt.AlignVCenter
        }

        MetricItem {
            visible: Plasmoid.configuration.showGpu
            labelText: "核显"
            valueText: root.formatWatts(root.gpuPowerW)
            Layout.alignment: compactRoot.isVertical ? Qt.AlignHCenter : Qt.AlignVCenter
        }

        MetricItem {
            visible: Plasmoid.configuration.showSystem
            labelText: "整机"
            valueText: root.formatWatts(root.systemPowerW)
            extraText: (Plasmoid.configuration.showBatteryPercent && root.hasBattery && root.batteryPercent >= 0)
                ? (root.batteryPercent + "%")
                : ""
            Layout.alignment: compactRoot.isVertical ? Qt.AlignHCenter : Qt.AlignVCenter
        }

        MetricItem {
            visible: Plasmoid.configuration.showMemory
            labelText: "内存"
            valueText: root.memPercent >= 0 ? (root.memPercent + "%") : "--%"
            Layout.alignment: compactRoot.isVertical ? Qt.AlignHCenter : Qt.AlignVCenter
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.expanded = !root.expanded
    }
}
