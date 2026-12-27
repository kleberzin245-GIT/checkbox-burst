import QtQuick
import qs.sdk

Popup {
    id: root

    readonly property int side: 12
    property int filled: 0

    ListModel { id: cells }

    Component.onCompleted: {
        for (let i = 0; i < side * side; i++)
            cells.append({ marked: false })
    }

    function setCell(i, value) {
        if (cells.get(i).marked === value)
            return
        cells.setProperty(i, "marked", value)
        filled += value ? 1 : -1
    }

    function clearAll() {
        for (let i = 0; i < cells.count; i++)
            setCell(i, false)
    }

    // Sorteia destinos, preferindo quadrados vazios e próximos
    function burst(from) {
        const amount = Number(plugin.setting("count", 6))
        const fx = from % side, fy = Math.floor(from / side)
        const list = []
        for (let i = 0; i < side * side; i++) {
            if (i === from)
                continue
            const d = Math.hypot(i % side - fx, Math.floor(i / side) - fy)
            list.push({ i: i, score: d + Math.random() * 3 + (cells.get(i).marked ? 100 : 0) })
        }
        list.sort((a, b) => a.score - b.score)
        list.slice(0, amount).forEach((t, n) => {
            const a = squares.itemAt(from), b = squares.itemAt(t.i)
            flyer.createObject(overlay, {
                x: a.x, y: a.y, size: a.width,
                toX: b.x, toY: b.y, target: t.i, delay: n * 25
            })
        })
    }

    Component {
        id: flyer

        Rectangle {
            id: piece
            property real size
            property real toX
            property real toY
            property int target
            property int delay

            width: size
            height: size
            radius: size * 0.2
            color: plugin.theme.mauve
            z: 10

            SequentialAnimation {
                running: true
                PauseAnimation { duration: piece.delay }
                ParallelAnimation {
                    NumberAnimation { target: piece; property: "x"; to: piece.toX; duration: 380; easing.type: Easing.OutBack }
                    NumberAnimation { target: piece; property: "y"; to: piece.toY; duration: 380; easing.type: Easing.OutBack }
                    NumberAnimation { target: piece; property: "rotation"; from: 0; to: 360; duration: 380 }
                }
                ScriptAction {
                    script: {
                        root.setCell(piece.target, true)
                        piece.destroy()
                    }
                }
            }
        }
    }

    PluginCard {
        anchors.fill: parent

        Column {
            anchors.centerIn: parent
            spacing: plugin.s(14)

            PluginText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.filled === cells.count ? "Tudo marcado!" : root.filled + " de " + cells.count
            }

            Item {
                width: board.width
                height: board.height

                Grid {
                    id: board
                    columns: root.side
                    spacing: plugin.s(4)
                    readonly property real cell: (Math.min(root.width - plugin.s(32), root.height - plugin.s(150)) - spacing * (root.side - 1)) / root.side

                    Repeater {
                        id: squares
                        model: cells

                        Rectangle {
                            width: board.cell
                            height: width
                            radius: width * 0.2
                            color: model.marked ? plugin.theme.mauve : plugin.theme.surface0
                            border.width: 1
                            border.color: model.marked ? plugin.theme.mauve : plugin.theme.overlay0
                            scale: mouse.pressed ? 0.75 : 1

                            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }
                            Behavior on color { ColorAnimation { duration: 180 } }

                            PluginText {
                                anchors.centerIn: parent
                                visible: model.marked
                                text: "✓"
                                color: plugin.theme.base
                                font.pixelSize: parent.width * 0.7
                            }

                            MouseArea {
                                id: mouse
                                anchors.fill: parent
                                onClicked: {
                                    root.setCell(index, true)
                                    root.burst(index)
                                }
                            }
                        }
                    }
                }

                Item { id: overlay; anchors.fill: parent }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: plugin.s(12)

                PluginText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Por clique"
                }

                PluginNumber {
                    settingKey: "count"
                    defaultValue: 6
                    from: 1
                    to: 30
                    stepSize: 1
                }

                PluginButton {
                    text: "Limpar"
                    onClicked: root.clearAll()
                }
            }
        }
    }
}
