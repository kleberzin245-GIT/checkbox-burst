import QtQuick
import qs.sdk

QuickActionTab {
    id: root

    property real preferredWidth: plugin.s(400)
    property real preferredExtraLength: plugin.s(160)

    readonly property real cell: plugin.s(26)
    readonly property real step: cell + plugin.s(5)
    readonly property int world: 100000      // quadrados em cada direção
    property var marks: ({})                 // só os marcados ficam na memória
    property int rev: 0
    property int total: 0

    function setCell(c, r, value) {
        const k = c + "," + r
        if (!!marks[k] === value)
            return
        if (value) marks[k] = true
        else delete marks[k]
        total += value ? 1 : -1
        rev++
    }

    function clearAll() {
        for (let i = overlay.children.length - 1; i >= 0; i--)
            overlay.children[i].destroy()
        marks = ({})
        total = 0
        rev++
    }

    function burst(c, r) {
        const amount = Number(plugin.setting("count", 6))
        const list = []
        for (let dx = -8; dx <= 8; dx++) {
            for (let dy = -8; dy <= 8; dy++) {
                const x = c + dx, y = r + dy
                if ((!dx && !dy) || x < 0 || y < 0 || x >= world || y >= world)
                    continue
                list.push({ c: x, r: y, score: Math.hypot(dx, dy) + Math.random() * 3 + (marks[x + "," + y] ? 100 : 0) })
            }
        }
        list.sort((a, b) => a.score - b.score)
        list.slice(0, amount).forEach((t, n) => flyer.createObject(overlay, {
            x: c * step, y: r * step, toX: t.c * step, toY: t.r * step,
            col: t.c, row: t.r, delay: n * 25
        }))
    }

    Component {
        id: flyer

        Rectangle {
            id: piece
            property real toX
            property real toY
            property int col
            property int row
            property int delay

            width: root.cell
            height: root.cell
            radius: width * 0.2
            color: plugin.theme.mauve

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
                        root.setCell(piece.col, piece.row, true)
                        piece.destroy()
                    }
                }
            }
        }
    }

    // Sem fundo próprio: o que aparece atrás é o fundo do painel
    Flickable {
        id: view
        anchors.fill: parent
        anchors.margins: plugin.s(12)
        anchors.bottomMargin: plugin.s(64)
        clip: true
        contentWidth: root.world * root.step
        contentHeight: root.world * root.step
        boundsBehavior: Flickable.StopAtBounds

        Component.onCompleted: {
            contentX = root.world / 2 * root.step
            contentY = root.world / 2 * root.step
        }

        readonly property int cols: Math.ceil(width / root.step) + 1
        readonly property int rows: Math.ceil(height / root.step) + 1
        readonly property int firstCol: Math.floor(contentX / root.step)
        readonly property int firstRow: Math.floor(contentY / root.step)

        // Só os quadrados visíveis existem de verdade
        Repeater {
            model: view.cols * view.rows

            Rectangle {
                readonly property int col: view.firstCol + index % view.cols
                readonly property int row: view.firstRow + Math.floor(index / view.cols)
                readonly property bool marked: root.rev >= 0 && !!root.marks[col + "," + row]

                x: col * root.step
                y: row * root.step
                width: root.cell
                height: root.cell
                radius: width * 0.2
                color: marked ? plugin.theme.mauve : Qt.alpha(plugin.theme.surface0, 0.25)
                border.width: 1
                border.color: marked ? plugin.theme.mauve : Qt.alpha(plugin.theme.text, 0.35)

                PluginText {
                    anchors.centerIn: parent
                    visible: parent.marked
                    text: "✓"
                    color: plugin.theme.base
                    font.pixelSize: root.cell * 0.7
                }
            }
        }

        Item { id: overlay }

        MouseArea {
            width: view.contentWidth
            height: view.contentHeight
            onClicked: mouse => {
                const c = Math.floor(mouse.x / root.step), r = Math.floor(mouse.y / root.step)
                if (mouse.x - c * root.step > root.cell || mouse.y - r * root.step > root.cell)
                    return
                if (root.marks[c + "," + r]) {
                    root.setCell(c, r, false)
                } else {
                    root.setCell(c, r, true)
                    root.burst(c, r)
                }
            }
        }
    }

    Flow {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: plugin.s(12)
        spacing: plugin.s(10)

        PluginText { text: root.total + " marcados" }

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
