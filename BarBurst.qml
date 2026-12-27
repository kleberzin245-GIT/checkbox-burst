import QtQuick
import qs.sdk

BarFace {
    id: root
    tooltip: "Checkbox Burst"
    onClicked: root.togglePopup("game")

    PluginIcon {
        text: "󰄲"
    }
}
