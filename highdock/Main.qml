import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: root

    width:  Screen.width
    // 固定高度：永不 resize（弹层关掉时不再缩窗口 → 不会闪）
    height: 48 + 8 + 560
    visible: true
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint

    property string overlay: ""        // "" | "sys" | "power" | "notif"
    property string sysExpanded: ""    // "" | "wifi" | "bt"

    // 日历当前显示的月份
    property int calYear:  new Date().getFullYear()
    property int calMonth: new Date().getMonth()   // 0–11

    onOverlayChanged: if (overlay !== "sys") sysExpanded = ""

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

    // ───────── C++ backend 提供的数据（没接也不会崩，只是空） ─────────
    // 键盘托盘：每个元素 { icon: "主题名" 或 "image://xxx" 或 "/绝对路径", tooltip: "...", id: "..." }
    readonly property var kbTrayItems: {
        if (typeof backend === "undefined") return []
        const v = backend.kbTray
        return (v && v.length !== undefined) ? v : []
    }
    // 应用托盘：同上
    readonly property var appTrayItems: {
        if (typeof backend === "undefined") return []
        const v = backend.appTray
        return (v && v.length !== undefined) ? v : []
    }
    // Wi-Fi 列表：每个元素 { ssid, signal, connected }
    readonly property var wifiList: {
        if (typeof backend === "undefined") return []
        const v = backend.wifiList
        return (v && v.length !== undefined) ? v : []
    }
    // 蓝牙列表：每个元素 { name, address, connected }
    readonly property var btList: {
        if (typeof backend === "undefined") return []
        const v = backend.btList
        return (v && v.length !== undefined) ? v : []
    }

    function closeOverlay() {
        overlay = ""
        sysExpanded = ""
    }

    function toggleSys() {
        if (overlay === "sys") {
            closeOverlay()
        } else {
            overlay = "sys"
            sysExpanded = ""
        }
    }

    // 窗口失焦（点了窗口外）→ 关闭弹层
    onActiveChanged: {
        if (!active && overlay !== "")
            closeOverlay()
    }

    function volumeIconName() {
        if (volume <= 0)  return "audio-volume-muted"
        if (volume < 34)  return "audio-volume-low"
        if (volume < 67)  return "audio-volume-medium"
        return "audio-volume-high"
    }

    function batteryIconName() {
        if (battery >= 90) return "battery-full"
        if (battery >= 60) return "battery-good"
        if (battery >= 30) return "battery-low"
        if (battery >= 15) return "battery-caution"
        return "battery-empty"
    }

    // ───────── 日历 ─────────
    function calFirstOffset(y, m) {
        return (new Date(y, m, 1).getDay() + 6) % 7
    }

    function calDateAt(i) {
        const off = calFirstOffset(calYear, calMonth)
        return new Date(calYear, calMonth, 1 - off + i)
    }

    function calTitle() {
        return calYear + "年" + (calMonth + 1) + "月"
    }

    function calPrev() {
        if (calMonth === 0) {
            calMonth = 11
            calYear = calYear - 1
        } else {
            calMonth = calMonth - 1
        }
    }

    function calNext() {
        if (calMonth === 11) {
            calMonth = 0
            calYear = calYear + 1
        } else {
            calMonth = calMonth + 1
        }
    }

    function calGoToday() {
        const d = new Date()
        calYear = d.getFullYear()
        calMonth = d.getMonth()
    }

    // ───────── 调 backend（没接的只打日志） ─────────
    function wifiConnect(ssid) {
        if (typeof backend !== "undefined" && typeof backend.wifiConnect === "function")
            backend.wifiConnect(ssid)
        else
            console.log("[Tideflow] 未接入 backend.wifiConnect:", ssid)
    }

    function btConnect(address) {
        if (typeof backend !== "undefined" && typeof backend.btConnect === "function")
            backend.btConnect(address)
        else
            console.log("[Tideflow] 未接入 backend.btConnect:", address)
    }

    function setWifi(on) {
        wifiOn = on
        if (typeof backend !== "undefined" && typeof backend.setWifiEnabled === "function")
            backend.setWifiEnabled(on)
    }

    function setBt(on) {
        btOn = on
        if (typeof backend !== "undefined" && typeof backend.setBtEnabled === "function")
            backend.setBtEnabled(on)
    }

    function openSettings() {
        if (typeof backend !== "undefined" && typeof backend.openSettings === "function")
            backend.openSettings()
        else
            console.log("[Tideflow] 未接入 backend.openSettings")
    }

    function expandSys(which) {
        if (sysExpanded === which) {
            sysExpanded = ""
            return
        }
        sysExpanded = which
        if (which === "wifi" && typeof backend !== "undefined" && typeof backend.wifiScan === "function")
            backend.wifiScan()
        if (which === "bt" && typeof backend !== "undefined" && typeof backend.btScan === "function")
            backend.btScan()
    }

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
            id: launcherArea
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

            ToolTip.visible: launchBtn.hovered
            ToolTip.text: "启动器"
            ToolTip.delay: 400
        }

        // 中：时钟（悬动坞，未改动）
        Item {
            id: clockArea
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

            ToolTip.visible: clockBtn.hovered
            ToolTip.text: "悬动坞 · 点击查看通知"
            ToolTip.delay: 400
        }

        // ── 键盘托盘 + 应用托盘：夹在悬动坞和系统托盘之间 ──
        Row {
            id: trayDock
            anchors.left: clockArea.right
            anchors.leftMargin: 28
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Row {
                id: kbTrayRow
                spacing: 2

                Repeater {
                    model: root.kbTrayItems
                    delegate: TrayIcon { item: modelData }
                }
            }

            Row {
                id: appTrayRow
                spacing: 2

                Repeater {
                    model: root.appTrayItems
                    delegate: TrayIcon { item: modelData }
                }
            }
        }

        // 右：GNOME 风格系统状态胶囊 + 电源
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Rectangle {
                id: sysPill
                width: pillRow.implicitWidth + 18
                height: 34
                radius: 17
                color: (pillMouse.containsMouse || root.overlay === "sys") ? theme.cardHover : theme.card
                border.width: 1
                border.color: theme.stroke

                Behavior on color { ColorAnimation { duration: theme.durFast } }

                MouseArea {
                    id: pillMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.toggleSys()
                }

                Row {
                    id: pillRow
                    anchors.centerIn: parent
                    spacing: 9

                    IconGlyph {
                        iconName: "network-wireless"
                        iconSize: 18
                        iconColor: root.wifiOn ? theme.ink : theme.inkDim
                        onTapped: root.toggleSys()
                        ToolTip.visible: hovered
                        ToolTip.text: "Wi-Fi：" + (root.wifiOn ? "已开启" : "已关闭")
                        ToolTip.delay: 400
                    }

                    IconGlyph {
                        iconName: "bluetooth"
                        iconSize: 18
                        iconColor: root.btOn ? theme.ink : theme.inkDim
                        onTapped: root.toggleSys()
                        ToolTip.visible: hovered
                        ToolTip.text: "蓝牙：" + (root.btOn ? "已开启" : "已关闭")
                        ToolTip.delay: 400
                    }

                    IconGlyph {
                        iconName: root.volumeIconName()
                        iconSize: 18
                        iconColor: theme.ink
                        onTapped: root.toggleSys()
                        ToolTip.visible: hovered
                        ToolTip.text: "音量：" + root.volume + "%"
                        ToolTip.delay: 400
                    }

                    IconGlyph {
                        iconName: root.batteryIconName()
                        iconSize: 18
                        iconColor: theme.ink
                        onTapped: root.toggleSys()
                        ToolTip.visible: hovered
                        ToolTip.text: "电池：" + root.battery + "%"
                        ToolTip.delay: 400
                    }
                }
            }

            TrayButton {
                iconName: "system-shutdown"
                tooltipText: "电源"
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
        visible: root.overlay !== "" || sysCard.visible || powerCard.visible || notifCard.visible

        // 弹层打开时整窗可点；关闭后只留顶栏可点（输入区域由 WinMask 控制）
        Connections {
            target: overlayLayer
            function onVisibleChanged() {
                if (typeof winMask === "undefined")
                    return
                if (overlayLayer.visible)
                    winMask.setFull()
                else
                    winMask.setBarOnly(48)
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeOverlay()
        }

        // ── 系统面板 ──
        Rectangle {
            id: sysCard
            readonly property bool shown: root.overlay === "sys"
            visible: shown || opacity > 0.001
            opacity: shown ? 1 : 0
            scale: shown ? 1 : 0.97

            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.top: parent.top
            width: 320
            height: sysCol.implicitHeight + 32
            radius: theme.rCard
            color: theme.cardActive
            border.width: 1
            border.color: theme.stroke

            Behavior on opacity { NumberAnimation { duration: theme.durBase } }
            Behavior on scale {
                NumberAnimation { duration: theme.durBase; easing.type: Easing.OutCubic }
            }

            transform: Translate {
                y: sysCard.shown ? 0 : -8
                Behavior on y {
                    NumberAnimation { duration: theme.durBase; easing.type: Easing.OutCubic }
                }
            }

            MouseArea { anchors.fill: parent; onClicked: {} }

            ColumnLayout {
                id: sysCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 16
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    IconGlyph {
                        iconName: root.batteryIconName()
                        iconSize: 18
                        iconColor: theme.inkDim
                        Layout.preferredWidth: 18
                        Layout.preferredHeight: 18
                    }

                    Text { text: "电池"; font.pixelSize: 13; color: theme.inkDim }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: root.battery + "%"
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: theme.ink
                    }

                    ToolButton {
                        id: settingsBtn
                        implicitWidth: 28
                        implicitHeight: 28
                        padding: 0
                        flat: true
                        display: AbstractButton.IconOnly
                        icon.name: "emblem-system"
                        icon.width: 16
                        icon.height: 16
                        icon.color: theme.inkDim
                        background: Rectangle {
                            radius: theme.rBtn
                            color: settingsBtn.hovered ? theme.hover : theme.none
                            Behavior on color { ColorAnimation { duration: theme.durFast } }
                        }
                        onClicked: root.openSettings()
                    }
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: theme.stroke }

                ToggleHeader {
                    Layout.fillWidth: true
                    iconName: "network-wireless"
                    labelText: "Wi-Fi"
                    isOn: root.wifiOn
                    expanded: root.sysExpanded === "wifi"
                    onToggled: (on) => root.setWifi(on)
                    onActivated: root.expandSys("wifi")
                }

                Item {
                    id: wifiExpander
                    Layout.fillWidth: true
                    Layout.preferredHeight: expandHeight
                    clip: true

                    property real expandHeight: root.sysExpanded === "wifi"
                        ? Math.min(wifiListCol.implicitHeight, 200) : 0

                    Behavior on expandHeight {
                        NumberAnimation { duration: theme.durBase; easing.type: Easing.OutCubic }
                    }

                    Column {
                        id: wifiListCol
                        width: parent.width
                        spacing: 2

                        Repeater {
                            model: root.wifiList

                            delegate: Rectangle {
                                id: wifiRow
                                required property var modelData

                                width: wifiListCol.width
                                height: 32
                                radius: theme.rBtn
                                color: wifiRowMouse.containsMouse ? theme.hover : theme.none
                                Behavior on color { ColorAnimation { duration: theme.durFast } }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 8

                                    IconGlyph {
                                        iconName: "network-wireless"
                                        iconSize: 16
                                        iconColor: theme.inkDim
                                        Layout.preferredWidth: 16
                                        Layout.preferredHeight: 16
                                    }

                                    Text {
                                        text: wifiRow.modelData.ssid ? String(wifiRow.modelData.ssid) : ""
                                        font.pixelSize: 13
                                        color: theme.ink
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }

                                    Text {
                                        visible: wifiRow.modelData.connected === true
                                        text: "已连接"
                                        font.pixelSize: 11
                                        color: theme.accent
                                    }
                                }

                                MouseArea {
                                    id: wifiRowMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: root.wifiConnect(String(wifiRow.modelData.ssid || ""))
                                }
                            }
                        }

                        Text {
                            visible: root.wifiList.length === 0
                            width: wifiListCol.width
                            height: 32
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: "没有找到网络"
                            font.pixelSize: 12
                            color: theme.inkDim
                        }
                    }
                }

                ToggleHeader {
                    Layout.fillWidth: true
                    iconName: "bluetooth"
                    labelText: "蓝牙"
                    isOn: root.btOn
                    expanded: root.sysExpanded === "bt"
                    onToggled: (on) => root.setBt(on)
                    onActivated: root.expandSys("bt")
                }

                Item {
                    id: btExpander
                    Layout.fillWidth: true
                    Layout.preferredHeight: expandHeight
                    clip: true

                    property real expandHeight: root.sysExpanded === "bt"
                        ? Math.min(btListCol.implicitHeight, 200) : 0

                    Behavior on expandHeight {
                        NumberAnimation { duration: theme.durBase; easing.type: Easing.OutCubic }
                    }

                    Column {
                        id: btListCol
                        width: parent.width
                        spacing: 2

                        Repeater {
                            model: root.btList

                            delegate: Rectangle {
                                id: btRow
                                required property var modelData

                                width: btListCol.width
                                height: 32
                                radius: theme.rBtn
                                color: btRowMouse.containsMouse ? theme.hover : theme.none
                                Behavior on color { ColorAnimation { duration: theme.durFast } }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 8

                                    IconGlyph {
                                        iconName: "bluetooth"
                                        iconSize: 16
                                        iconColor: theme.inkDim
                                        Layout.preferredWidth: 16
                                        Layout.preferredHeight: 16
                                    }

                                    Text {
                                        text: btRow.modelData.name ? String(btRow.modelData.name) : ""
                                        font.pixelSize: 13
                                        color: theme.ink
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }

                                    Text {
                                        visible: btRow.modelData.connected === true
                                        text: "已连接"
                                        font.pixelSize: 11
                                        color: theme.accent
                                    }
                                }

                                MouseArea {
                                    id: btRowMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: root.btConnect(String(btRow.modelData.address || btRow.modelData.name || ""))
                                }
                            }
                        }

                        Text {
                            visible: root.btList.length === 0
                            width: btListCol.width
                            height: 32
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: "没有找到蓝牙设备"
                            font.pixelSize: 12
                            color: theme.inkDim
                        }
                    }
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: theme.stroke }

                SliderRow {
                    Layout.fillWidth: true
                    labelText: "音量"
                    iconName: root.volumeIconName()
                    value: root.volume
                    onMoved: (v) => root.volume = v
                }

                SliderRow {
                    Layout.fillWidth: true
                    labelText: "亮度"
                    iconName: "video-display-brightness"
                    value: root.brightness
                    onMoved: (v) => root.brightness = v
                }
            }
        }

        // ── 电源菜单 ──
        Rectangle {
            id: powerCard
            readonly property bool shown: root.overlay === "power"
            visible: shown || opacity > 0.001
            opacity: shown ? 1 : 0
            scale: shown ? 1 : 0.97

            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.top: parent.top
            width: 200
            height: powerCol.implicitHeight + 16
            radius: theme.rCard
            color: theme.cardActive
            border.width: 1
            border.color: theme.stroke

            Behavior on opacity { NumberAnimation { duration: theme.durBase } }
            Behavior on scale {
                NumberAnimation { duration: theme.durBase; easing.type: Easing.OutCubic }
            }

            transform: Translate {
                y: powerCard.shown ? 0 : -8
                Behavior on y {
                    NumberAnimation { duration: theme.durBase; easing.type: Easing.OutCubic }
                }
            }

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

        // ── 通知中心 + 日历 + 天气 ──
        Rectangle {
            id: notifCard
            readonly property bool shown: root.overlay === "notif"
            visible: shown || opacity > 0.001
            opacity: shown ? 1 : 0
            scale: shown ? 1 : 0.96

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: notifRow.implicitWidth + 32
            height: notifRow.implicitHeight + 32
            radius: theme.rCard
            color: theme.cardActive
            border.width: 1
            border.color: theme.stroke

            Behavior on opacity { NumberAnimation { duration: theme.durBase } }
            Behavior on scale {
                NumberAnimation { duration: theme.durBase; easing.type: Easing.OutCubic }
            }

            transform: Translate {
                y: notifCard.shown ? 0 : -12
                Behavior on y {
                    NumberAnimation { duration: theme.durBase; easing.type: Easing.OutCubic }
                }
            }

            MouseArea { anchors.fill: parent; onClicked: {} }

            RowLayout {
                id: notifRow
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 16
                spacing: 18

                // ── 左：通知 ──
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 260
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

                Rectangle {
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true
                    color: theme.stroke
                }

                // ── 右：日历（上） + 天气（下） ──
                ColumnLayout {
                    Layout.preferredWidth: 232
                    spacing: 12

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                text: root.calTitle()
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                                color: theme.ink
                                Layout.fillWidth: true
                            }

                            ToolButton {
                                id: calTodayBtn
                                text: "今天"
                                flat: true
                                font.pixelSize: 11
                                padding: 4
                                background: Rectangle {
                                    radius: theme.rBtn
                                    color: calTodayBtn.hovered ? theme.hover : theme.none
                                }
                                onClicked: root.calGoToday()
                            }

                            ToolButton {
                                id: calPrevBtn
                                flat: true
                                padding: 4
                                display: AbstractButton.IconOnly
                                icon.name: "go-previous-symbolic"
                                icon.width: 14
                                icon.height: 14
                                icon.color: theme.inkDim
                                background: Rectangle {
                                    radius: theme.rBtn
                                    color: calPrevBtn.hovered ? theme.hover : theme.none
                                }
                                onClicked: root.calPrev()
                            }

                            ToolButton {
                                id: calNextBtn
                                flat: true
                                padding: 4
                                display: AbstractButton.IconOnly
                                icon.name: "go-next-symbolic"
                                icon.width: 14
                                icon.height: 14
                                icon.color: theme.inkDim
                                background: Rectangle {
                                    radius: theme.rBtn
                                    color: calNextBtn.hovered ? theme.hover : theme.none
                                }
                                onClicked: root.calNext()
                            }
                        }

                        Row {
                            spacing: 0

                            Repeater {
                                model: ["一", "二", "三", "四", "五", "六", "日"]
                                delegate: Text {
                                    required property string modelData
                                    width: 33
                                    height: 20
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    text: modelData
                                    font.pixelSize: 11
                                    color: theme.inkDim
                                }
                            }
                        }

                        Grid {
                            columns: 7
                            spacing: 0

                            Repeater {
                                model: 42

                                delegate: Item {
                                    id: dayCell
                                    required property int index

                                    readonly property var cellDate: root.calDateAt(index)
                                    readonly property bool inMonth: cellDate.getMonth() === root.calMonth
                                        && cellDate.getFullYear() === root.calYear
                                    readonly property bool today: root.now.getFullYear() === cellDate.getFullYear()
                                        && root.now.getMonth() === cellDate.getMonth()
                                        && root.now.getDate() === cellDate.getDate()

                                    width: 33
                                    height: 30

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 28
                                        height: 28
                                        radius: 14
                                        color: dayCell.today ? theme.accent : theme.none

                                        Text {
                                            anchors.centerIn: parent
                                            text: dayCell.cellDate.getDate()
                                            font.pixelSize: 12
                                            font.weight: dayCell.today ? Font.DemiBold : Font.Normal
                                            color: dayCell.today ? "white"
                                                : (dayCell.inMonth ? theme.ink : theme.inkDim)
                                            opacity: dayCell.inMonth || dayCell.today ? 1.0 : 0.5
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // 天气（静态占位）
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        IconGlyph {
                            iconName: "weather-clear"
                            iconSize: 36
                            iconColor: theme.accent
                            Layout.preferredWidth: 36
                            Layout.preferredHeight: 36
                        }

                        ColumnLayout {
                            spacing: 0

                            Text {
                                text: "22°"
                                font.pixelSize: 22
                                font.weight: Font.DemiBold
                                color: theme.ink
                            }

                            Text {
                                text: "晴 · 福州"
                                font.pixelSize: 12
                                color: theme.inkDim
                            }
                        }

                        Item { Layout.fillWidth: true }
                    }
                }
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

    component IconGlyph: ToolButton {
        id: ig

        property string iconName:  ""
        property color  iconColor: theme.ink
        property int    iconSize:  18
        signal tapped()

        implicitWidth:  iconSize
        implicitHeight: iconSize

        flat: true
        padding: 0
        display: AbstractButton.IconOnly

        icon.name: ig.iconName
        icon.width: ig.iconSize
        icon.height: ig.iconSize
        icon.color: ig.iconColor

        background: null

        onClicked: ig.tapped()
    }

    component TrayButton: Item {
        id: tb

        property string iconName:    ""
        property string labelText:   ""
        property string tooltipText: ""
        property bool   active:      false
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

        ToolTip.visible: btn.hovered && tb.tooltipText.length > 0
        ToolTip.text: tb.tooltipText
        ToolTip.delay: 400
    }

    component TrayIcon: Item {
        id: ti

        property var item: ({})
        property string iconString: (item && item.icon) ? String(item.icon) : ""
        property string tipText: (item && item.tooltip) ? String(item.tooltip)
            : (item && item.name ? String(item.name) : "")

        readonly property bool isImage: iconString.indexOf("/") === 0
            || iconString.indexOf("image://") === 0
            || iconString.indexOf("file:") === 0

        width: 30
        height: 34

        Rectangle {
            anchors.fill: parent
            radius: theme.rBtn
            color: tiHover.hovered ? theme.hover : theme.none
            Behavior on color { ColorAnimation { duration: theme.durFast } }
        }

        Image {
            visible: ti.isImage
            anchors.centerIn: parent
            width: 20
            height: 20
            source: ti.isImage ? ti.iconString : ""
            sourceSize.width: 40
            sourceSize.height: 40
            fillMode: Image.PreserveAspectFit
        }

        IconGlyph {
            visible: !ti.isImage
            anchors.centerIn: parent
            width: 20
            height: 20
            iconName: ti.isImage ? "" : ti.iconString
            iconSize: 20
            iconColor: theme.ink
        }

        HoverHandler { id: tiHover }

        ToolTip.visible: tiHover.hovered && ti.tipText.length > 0
        ToolTip.text: ti.tipText
        ToolTip.delay: 400

        MouseArea {
            anchors.fill: parent
            onClicked: {
                if (typeof backend !== "undefined" && typeof backend.trayClicked === "function")
                    backend.trayClicked(ti.item && ti.item.id !== undefined ? ti.item.id : ti.iconString)
            }
        }
    }

    component ToggleHeader: Rectangle {
        id: th

        property string iconName:  ""
        property string labelText: ""
        property bool   isOn:      false
        property bool   expanded:  false
        signal toggled(bool on)
        signal activated()

        implicitHeight: 38
        radius: theme.rBtn
        color: thHover.hovered ? theme.hover : theme.none
        Behavior on color { ColorAnimation { duration: theme.durFast } }

        MouseArea {
            id: thHover
            anchors.fill: parent
            hoverEnabled: true
            onClicked: th.activated()
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            IconGlyph {
                iconName: th.iconName
                iconSize: 18
                iconColor: theme.inkDim
                Layout.preferredWidth: 18
                Layout.preferredHeight: 18
                onTapped: th.activated()
            }

            Text {
                text: th.labelText
                font.pixelSize: 13
                color: theme.ink
                Layout.fillWidth: true
            }

            Text {
                text: "›"
                font.pixelSize: 16
                color: theme.inkDim
                rotation: th.expanded ? 90 : 0
                Behavior on rotation {
                    NumberAnimation { duration: theme.durBase; easing.type: Easing.OutCubic }
                }
            }

            Rectangle {
                width: 30
                height: 17
                radius: 9
                color: th.isOn ? theme.accent : Qt.rgba(0, 0, 0, 0.15)
                Behavior on color { ColorAnimation { duration: theme.durBase } }

                Rectangle {
                    width: 13
                    height: 13
                    radius: 7
                    y: 2
                    x: th.isOn ? 15 : 2
                    color: "white"
                    Behavior on x {
                        NumberAnimation { duration: theme.durBase; easing.type: Easing.OutCubic }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: th.toggled(!th.isOn)
                }
            }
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
        property real   value:     0
        signal moved(real v)

        spacing: 6

        RowLayout {
            spacing: 8

            IconGlyph {
                iconName: srow.iconName
                iconSize: 16
                iconColor: theme.inkDim
                Layout.preferredWidth: 16
                Layout.preferredHeight: 16
            }

            Text {
                text: srow.labelText
                font.pixelSize: 13
                color: theme.inkDim
                Layout.fillWidth: true
            }

            Text {
                text: Math.round(srow.value) + "%"
                font.pixelSize: 13
                font.weight: Font.DemiBold
                color: theme.ink
            }
        }

        Slider {
            id: sl
            Layout.fillWidth: true
            implicitHeight: 24
            from: 0
            to: 100
            value: srow.value
            onMoved: srow.moved(Math.round(value))

            background: Rectangle {
                x: sl.leftPadding
                y: sl.topPadding + (sl.availableHeight - height) / 2
                width: sl.availableWidth
                height: 10
                radius: height / 2
                color: Qt.rgba(0, 0, 0, 0.10)

                Rectangle {
                    width: parent.width * sl.visualPosition
                    height: parent.height
                    radius: parent.radius
                    color: theme.accent
                }
            }

            handle: Rectangle {
                x: sl.leftPadding + sl.visualPosition * (sl.availableWidth - width)
                y: sl.topPadding + (sl.availableHeight - height) / 2
                width: 16
                height: 16
                radius: width / 2
                color: "white"
                border.width: 2
                border.color: theme.accent
            }
        }

        Connections {
            target: srow
            function onValueChanged() {
                const v = Math.round(srow.value)
                if (Math.round(sl.value) !== v)
                    sl.value = v
            }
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
            onClicked: { sw.toggled(!sw.isOn) }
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