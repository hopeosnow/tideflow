import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: root

    width:  Screen.width
    height: overlay === "" ? 48 : 48 + 340
    visible: true
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint

    property string overlay: ""        // "" | "sys" | "power" | "notif"

    // ═════════════════════════════════════════
    // 设计令牌
    // ═════════════════════════════════════════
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
        readonly property int   rBtn:       8
        readonly property int   durFast:    120
        readonly property int   durBase:    180
        readonly property int   cellW:      112
        readonly property int   cellH:      126
        readonly property color hover:      Qt.rgba(0, 0, 0, 0.07)
        readonly property color none:       Qt.rgba(0, 0, 0, 0)
    }

    property int  volume:     65
    property int  brightness: 80
    property int  battery:    76
    property bool wifiOn:     true
    property bool btOn:       false
    property date now:        new Date()

    function closeOverlay() { overlay = "" }

    // ═════════════════════════════════════════
    // 顶栏
    // ═════════════════════════════════════════
    Rectangle {
        id: bar
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 48
        radius: theme.rCard
        color: theme.glass
        border.width: 1
        border.color: theme.stroke
    }

    Item {
        anchors.fill: bar
        anchors.leftMargin: 8
        anchors.rightMargin: 8

        // 左：启动器
        Item {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 34
            height: 34

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: theme.accent
                scale: launchBtn.hovered ? 1.06 : 1.0
                Behavior on scale {
                    NumberAnimation { duration: theme.durFast; easing.type: Easing.OutQuad }
                }
            }

            ToolButton {
                id: launchBtn
                anchors.fill: parent
                flat: true
                padding: 0
                display: AbstractButton.IconOnly
                icon.name: "view-app-grid-symbolic"
                icon.width: 18
                icon.height: 18
                icon.color: "white"
                background: null
                onClicked: { console.log("click launcher"); root.closeOverlay() }
            }
        }

        // 中：时钟
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            width:  clockText.implicitWidth + 24
            height: 34

            Rectangle {
                anchors.fill: parent
                radius: theme.rBtn
                color: clockBtn.hovered ? theme.hover : theme.none
                Behavior on color { ColorAnimation { duration: theme.durFast } }
            }

            Text {
                id: clockText
                anchors.centerIn: parent
                text: Qt.formatDateTime(root.now, "yyyy/MM/dd   HH:mm:ss")
                font.pixelSize: 20
                font.weight: Font.Bold
                color: theme.ink
            }

            ToolButton {
                id: clockBtn
                anchors.fill: parent
                flat: true
                padding: 0
                background: null
                onClicked: {
                    console.log("click clock")
                    root.overlay = (root.overlay === "notif") ? "" : "notif"
                }
            }
        }

        // 右：托盘
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            TrayButton {
                iconName: "network-wireless"
                active: root.wifiOn
                onClicked: { console.log("click wifi"); root.overlay = (root.overlay === "sys") ? "" : "sys" }
            }
            TrayButton {
                iconName: "bluetooth"
                active: root.btOn
                onClicked: { console.log("click bt"); root.overlay = (root.overlay === "sys") ? "" : "sys" }
            }
            TrayButton {
                iconName: "audio-volume-medium"
                onClicked: { console.log("click vol"); root.overlay = (root.overlay === "sys") ? "" : "sys" }
            }
            TrayButton {
                iconName: "battery-good"
                labelText: root.battery + "%"
                onClicked: { console.log("click bat"); root.overlay = (root.overlay === "sys") ? "" : "sys" }
            }
            TrayButton {
                iconName: "system-shutdown"
                onClicked: { console.log("click power"); root.overlay = (root.overlay === "power") ? "" : "power" }
            }
        }
    }

    // ═════════════════════════════════════════
    // 弹层
    // ═════════════════════════════════════════
    Item {
        id: overlayLayer
        anchors.top: bar.bottom
        anchors.topMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        visible: root.overlay !== ""

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeOverlay()
        }

        // ── 系统面板 ──
        Rectangle {
            id: sysCard
            visible: root.overlay === "sys"
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.top: parent.top
            width: 300
            height: sysCol.implicitHeight + 32
            radius: theme.rCard
            color: theme.cardActive
            border.width: 1
            border.color: theme.stroke

            MouseArea { anchors.fill: parent; onClicked: {} }

            ColumnLayout {
                id: sysCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 16
                spacing: 10

                RowLayout {
                    spacing: 8
                    IconLabel { iconName: "battery-good" }
                    Text { text: "电池"; font.pixelSize: 13; color: theme.inkDim }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: root.battery + "%"
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: theme.ink
                    }
                }

                SliderRow {
                    Layout.fillWidth: true
                    labelText: "音量"
                    iconName: "audio-volume-medium"
                    initValue: root.volume
                    onMoved: (v) => root.volume = v
                }

                SliderRow {
                    Layout.fillWidth: true
                    labelText: "亮度"
                    iconName: "video-display-brightness"
                    initValue: root.brightness
                    onMoved: (v) => root.brightness = v
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: theme.stroke
                }

                RowLayout {
                    spacing: 12
                    SwitchRow {
                        labelText: "Wi-Fi"
                        isOn: root.wifiOn
                        onToggled: (on) => root.wifiOn = on
                    }
                    SwitchRow {
                        labelText: "蓝牙"
                        isOn: root.btOn
                        onToggled: (on) => root.btOn = on
                    }
                    Item { Layout.fillWidth: true }
                }
            }
        }

        // ── 电源菜单 ──
        Rectangle {
            id: powerCard
            visible: root.overlay === "power"
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.top: parent.top
            width: 200
            height: powerCol.implicitHeight + 16
            radius: theme.rCard
            color: theme.cardActive
            border.width: 1
            border.color: theme.stroke

            MouseArea { anchors.fill: parent; onClicked: {} }

            ColumnLayout {
                id: powerCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 8
                spacing: 2

                MenuRow { Layout.fillWidth: true; labelText: "锁定"; iconName: "system-lock-screen"
                    onClicked: { console.log("lock");     root.closeOverlay() } }
                MenuRow { Layout.fillWidth: true; labelText: "睡眠"; iconName: "system-suspend"
                    onClicked: { console.log("sleep");    root.closeOverlay() } }
                MenuRow { Layout.fillWidth: true; labelText: "重启"; iconName: "system-reboot"
                    onClicked: { console.log("reboot");   root.closeOverlay() } }
                MenuRow { Layout.fillWidth: true; labelText: "关机"; iconName: "system-shutdown"
                    onClicked: { console.log("poweroff"); root.closeOverlay() } }
            }
        }

        // ── 通知中心 ──
        Rectangle {
            id: notifCard
            visible: root.overlay === "notif"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: 340
            height: 240
            radius: theme.rCard
            color: theme.cardActive
            border.width: 1
            border.color: theme.stroke

            MouseArea { anchors.fill: parent; onClicked: {} }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 10

                Text {
                    text: "通知"
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: theme.ink
                }
                Rectangle { Layout.fillWidth: true; height: 1; color: theme.stroke }
                Item { Layout.fillHeight: true }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "暂无通知"
                    font.pixelSize: 13
                    color: theme.inkDim
                }
                Item { Layout.fillHeight: true }
            }
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    // ═════════════════════════════════════════
    // 内联组件
    // ═════════════════════════════════════════

    component TrayButton: Item {
        id: tb

        property string iconName:  ""
        property string labelText: ""
        property bool   active:    false
        signal clicked()

        implicitWidth:  labelText.length > 0 ? 58 : 34
        implicitHeight: 34
        width:  implicitWidth
        height: implicitHeight

        ToolButton {
            id: btn
            anchors.fill: parent
            flat: true
            padding: 0
            display: tb.labelText.length > 0 ? AbstractButton.TextBesideIcon
                : AbstractButton.IconOnly
            text: tb.labelText
            font.pixelSize: 10
            icon.name: tb.iconName
            icon.width: 20
            icon.height: 20
            icon.color: tb.active ? theme.accent : theme.ink

            background: Rectangle {
                radius: theme.rBtn
                color: (btn.hovered || tb.active) ? theme.hover : theme.none
                Behavior on color { ColorAnimation { duration: theme.durFast } }
            }

            onClicked: tb.clicked()
        }
    }

    component IconLabel: Item {
        id: il

        property string iconName: ""
        implicitWidth: 18
        implicitHeight: 18
        width:  implicitWidth
        height: implicitHeight

        ToolButton {
            anchors.fill: parent
            flat: true
            padding: 0
            display: AbstractButton.IconOnly
            icon.name: il.iconName
            icon.width: 16
            icon.height: 16
            icon.color: theme.inkDim
            background: null
        }
    }

    component SliderRow: ColumnLayout {
        id: srow

        property string labelText: ""
        property string iconName:  ""
        property real   initValue: 0
        signal moved(real v)

        spacing: 4

        RowLayout {
            spacing: 8
            IconLabel { iconName: srow.iconName }
            Text {
                text: srow.labelText
                font.pixelSize: 13
                color: theme.inkDim
                Layout.fillWidth: true
            }
            Text {
                text: Math.round(sl.value) + "%"
                font.pixelSize: 13
                font.weight: Font.DemiBold
                color: theme.ink
            }
        }

        Slider {
            id: sl
            Layout.fillWidth: true
            from: 0
            to: 100
            value: srow.initValue
            onMoved: srow.moved(value)
        }
    }

    component SwitchRow: Rectangle {
        id: sw

        property string labelText: ""
        property bool   isOn:      false
        signal toggled(bool on)

        implicitWidth:  swRow.implicitWidth + 20
        implicitHeight: 30
        radius: theme.rBtn
        color: swHover.containsMouse ? theme.hover : theme.none
        Behavior on color { ColorAnimation { duration: theme.durFast } }

        RowLayout {
            id: swRow
            anchors.centerIn: parent
            spacing: 6
            Text { text: sw.labelText; font.pixelSize: 13; color: theme.ink }
            Rectangle {
                width: 30; height: 17; radius: 9
                color: sw.isOn ? theme.accent : Qt.rgba(0, 0, 0, 0.15)
                Behavior on color { ColorAnimation { duration: theme.durBase } }
                Rectangle {
                    width: 13; height: 13; radius: 7
                    y: 2
                    x: sw.isOn ? 15 : 2
                    color: "white"
                    Behavior on x { NumberAnimation { duration: theme.durBase; easing.type: Easing.OutCubic } }
                }
            }
        }

        MouseArea {
            id: swHover
            anchors.fill: parent
            hoverEnabled: true
            onClicked: { sw.isOn = !sw.isOn; sw.toggled(sw.isOn) }
        }
    }

    component MenuRow: Item {
        id: mr

        property string labelText: ""
        property string iconName:  ""
        signal clicked()

        implicitHeight: 36

        ToolButton {
            id: mbtn
            anchors.fill: parent
            flat: true
            padding: 0
            leftPadding: 12
            rightPadding: 12
            display: AbstractButton.TextBesideIcon
            text: mr.labelText
            font.pixelSize: 13
            icon.name: mr.iconName
            icon.width: 18
            icon.height: 18
            icon.color: theme.inkDim

            background: Rectangle {
                radius: theme.rBtn
                color: mbtn.hovered ? theme.hover : theme.none
                Behavior on color { ColorAnimation { duration: theme.durFast } }
            }

            onClicked: mr.clicked()
        }
    }
}