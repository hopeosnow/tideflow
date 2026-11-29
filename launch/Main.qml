import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import QtQml.Models

ApplicationWindow {
    id: root

    visible: true
    visibility: Window.FullScreen
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint

    QtObject {
        id: theme
        readonly property color glass:      Qt.rgba(1, 1, 1, 0.72)
        readonly property color card:       Qt.rgba(1, 1, 1, 0.42)
        readonly property color cardHover:  Qt.rgba(1, 1, 1, 0.88)
        readonly property color cardActive: Qt.rgba(1, 1, 1, 0.96)
        readonly property color stroke:     Qt.rgba(1, 1, 1, 0.55)
        readonly property color ink:        "#1c1c1e"
        readonly property color inkDim:     Qt.rgba(0, 0, 0, 0.42)
        readonly property color accent:     "#0a84ff"
        readonly property int   rWindow:    24
        readonly property int   rCard:      16
        readonly property int   durFast:    120
        readonly property int   durBase:    180
        readonly property int   cellW:      112
        readonly property int   cellH:      126
    }

    property int selIndex: 0

    onActiveChanged: {
        if (!active) Qt.quit()
    }

    // ── 最底层：铺满窗口的点击关闭区 ──
    Item {
        id: backdrop
        anchors.fill: parent
        z: -1

        TapHandler {
            onTapped: Qt.quit()
        }
    }

    // ── 玻璃底 ──
    Rectangle {
        id: glass
        anchors.fill: parent
        radius: theme.rWindow
        color: theme.glass
        border.width: 1
        border.color: theme.stroke
        clip: true
        z: 0

        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: parent.radius - 1
            gradient: Gradient {
                GradientStop { position: 0.00; color: Qt.rgba(1, 1, 1, 0.30) }
                GradientStop { position: 0.45; color: Qt.rgba(1, 1, 1, 0.00) }
                GradientStop { position: 1.00; color: Qt.rgba(0, 0, 0, 0.05) }
            }
        }
    }

    // ── 内容 ──
    ColumnLayout {
        id: content
        anchors.fill: parent
        anchors.margins: 10
        anchors.topMargin: 10 + Math.round(root.height / 25)
        anchors.bottomMargin: 20 + Math.round(root.height / 8)
        spacing: 14
        opacity: 0
        z: 1
        Component.onCompleted: contentFade.start()

        TextField {
            id: searchInput
            Layout.fillWidth: false
            placeholderText: "搜索应用…"
            font.pixelSize: 17
            color: theme.ink
            leftPadding: 46
            rightPadding: 16
            topPadding: 12
            bottomPadding: 12
            selectByMouse: true
            focus: true
            Layout.maximumWidth: 520
            Layout.minimumWidth: 300
            Layout.preferredWidth: Math.min(320, root.width * 0.45)
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredHeight: 50

            background: Rectangle {
                radius: 20
                color: Qt.rgba(0, 0, 0, 0.05)
                border.width: 1
                border.color: searchInput.activeFocus
                    ? Qt.rgba(0.04, 0.52, 1.0, 0.55)
                    : Qt.rgba(0, 0, 0, 0.08)
                Behavior on border.color {
                    ColorAnimation { duration: theme.durBase }
                }
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                text: "⌕"
                font.pixelSize: 11
                color: theme.inkDim
                opacity: searchInput.text.length ? 0.35 : 0.62
                Behavior on opacity { NumberAnimation { duration: theme.durFast } }
            }

            Keys.onPressed: (e) => {
                const cols = Math.max(1, Math.floor(grid.width / grid.cellWidth))
                if (e.key === Qt.Key_Down) {
                    root.selIndex = Math.min(root.selIndex + cols, grid.count - 1)
                    e.accepted = true
                } else if (e.key === Qt.Key_Up) {
                    root.selIndex = Math.max(root.selIndex - cols, 0)
                    e.accepted = true
                } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                    root.launchAt(root.selIndex)
                    e.accepted = true
                } else if (e.key === Qt.Key_Escape) {
                    Qt.quit()
                    e.accepted = true
                }
            }

            Component.onCompleted: forceActiveFocus()
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            // ── 瀑布空白处点击关闭（在 GridView 下面，先声明）──
            TapHandler {
                onTapped: Qt.quit()
            }

            GridView {
                id: grid
                anchors.fill: parent
                clip: true
                cellWidth: theme.cellW
                cellHeight: theme.cellH
                model: visibleModel
                boundsBehavior: Flickable.StopAtBounds

                currentIndex: Math.min(root.selIndex, count - 1)
                TapHandler {
                    onTapped: (point) => {
                        // 判断点的是不是空白（不是 delegate）
                        Qt.quit()
                    }
                }
                displaced: Transition {
                    NumberAnimation {
                        properties: "x,y"
                        duration: theme.durBase
                        easing.type: Easing.OutCubic
                    }
                }
                add: Transition {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: theme.durBase }
                }
                remove: Transition {
                    NumberAnimation { property: "opacity"; to: 0; duration: theme.durFast }
                }

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                    width: 6
                }

                delegate: Item {
                    id: cell

                    required property int    index
                    required property string name
                    required property string icon
                    required property string comment
                    required property string categories
                    required property string groupId
                    required property int    originIndex

                    width: grid.cellWidth
                    height: grid.cellHeight

                    readonly property bool hovered:  hover.hovered
                    readonly property bool selected: GridView.isCurrentItem

                    Rectangle {
                        id: card
                        anchors.fill: parent
                        anchors.margins: 6
                        radius: theme.rCard

                        color: cell.selected ? theme.cardActive
                            : cell.hovered  ? theme.cardHover
                                : theme.card
                        border.width: 1
                        border.color: cell.selected
                            ? Qt.rgba(0.04, 0.52, 1.0, 0.45)
                            : theme.stroke

                        scale:   cell.hovered ? 1.045 : 1.0
                        opacity: cell.hovered || cell.selected ? 1.0 : 0.94

                        Behavior on scale   { NumberAnimation { duration: theme.durFast; easing.type: Easing.OutQuad } }
                        Behavior on color   { ColorAnimation  { duration: theme.durFast } }
                        Behavior on opacity { NumberAnimation { duration: theme.durFast } }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 8

                            Item {
                                Layout.alignment: Qt.AlignHCenter
                                width: 46
                                height: 46
                                scale: cell.hovered ? 1.06 : 1.0
                                Behavior on scale {
                                    NumberAnimation { duration: theme.durFast; easing.type: Easing.OutQuad }
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 12
                                    color: Qt.rgba(0, 0, 0, 0.06)
                                }

                                Image {
                                    id: appIcon
                                    anchors.centerIn: parent
                                    width: 34
                                    height: 34
                                    sourceSize.width: 68
                                    sourceSize.height: 68
                                    fillMode: Image.PreserveAspectFit
                                    asynchronous: true
                                    smooth: true
                                    source: cell.icon ? "image://theme/" + cell.icon : ""
                                    visible: status === Image.Ready
                                }
                            }

                            Text {
                                text: cell.name
                                font.pixelSize: 12
                                color: theme.ink
                                elide: Text.ElideRight
                                horizontalAlignment: Text.AlignHCenter
                                Layout.alignment: Qt.AlignHCenter
                                Layout.maximumWidth: grid.cellWidth - 24
                            }
                        }
                    }

                    HoverHandler { id: hover }
                    TapHandler { onTapped: root.launchAt(cell.originIndex) }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: grid.count === 0
                text: "没有匹配的应用"
                font.pixelSize: 15
                color: theme.inkDim
            }
        }
    }

    NumberAnimation {
        id: contentFade
        target: content
        property: "opacity"
        to: 1
        duration: 180
        easing.type: Easing.OutCubic
    }

    function launchAt(i) {
        if (i < 0 || i >= backend.apps.length) return
        const ok = backend.launch(i)
        if (ok) Qt.quit()
        else console.warn("启动失败:", i)
    }

    ListModel { id: visibleModel }

    function rebuildVisible() {
        const src = backend.apps
        const q = searchInput.text.trim().toLowerCase()
        visibleModel.clear()
        for (let i = 0; i < src.length; ++i) {
            const it = src[i]
            const hit = (q === "")
                || it.name.toLowerCase().includes(q)
                || it.comment.toLowerCase().includes(q)
            if (!hit) continue
            visibleModel.append({
                "name":       it.name,
                "icon":       it.icon,
                "comment":    it.comment,
                "categories": it.categories,
                "groupId":    "",
                "originIndex": i
            })
        }
        root.selIndex = 0
    }

    Component.onCompleted: rebuildVisible()

    Connections {
        target: searchInput
        function onTextChanged() { root.rebuildVisible() }
    }
}