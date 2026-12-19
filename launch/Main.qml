import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtCore

ApplicationWindow {
    id: root
    visible: true
    visibility: Window.FullScreen
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    title: "Tideflow"

    // ─────────────────────────────── 主题（旧版设计令牌，未改动）───────────────────────────────
    QtObject {
        id: theme
        readonly property color glass: Qt.rgba(1, 1, 1, 0.72)
        readonly property color card: Qt.rgba(1, 1, 1, 0.42)
        readonly property color cardHover: Qt.rgba(1, 1, 1, 0.88)
        readonly property color cardActive: Qt.rgba(1, 1, 1, 0.96)
        readonly property color stroke: Qt.rgba(1, 1, 1, 0.55)
        readonly property color ink: "#1c1c1e"
        readonly property color inkDim: Qt.rgba(0, 0, 0, 0.42)
        readonly property color accent: "#0a84ff"
        readonly property int rWindow: 24
        readonly property int rCard: 16
        readonly property int durFast: 120
        readonly property int durBase: 180
        readonly property int cellW: 112
        readonly property int cellH: 126
        // 应用列表区域占屏幕宽高的比例
        readonly property real gridRatio: 0.75
    }

    // ──────────────────────── 配置（ini 持久化）────────────────────────
    QtObject {
        Component.onCompleted: {
            Qt.application.organization = "tideflow"
            Qt.application.name = "launcher"
        }
    }

    Settings {
        id: cfg
        property string order: "[]"
    }

    // ─────────────────────────────── 数据 ───────────────────────────────
    readonly property bool hasBackend: typeof backend !== "undefined"
    property var allOrder: []
    property var visibleOrder: []
    property int selIndex: 0
    readonly property bool searching: searchInput.text.trim().length > 0

    onActiveChanged: {
        if (!active)
            Qt.quit()
    }

    function appNameOf(i) {
        if (!root.hasBackend)
            return ""
        const it = backend.apps[i]
        return it && it.name ? String(it.name) : ""
    }

    function loadOrder() {
        if (!root.hasBackend) {
            allOrder = []
            return
        }
        const n = backend.apps.length
        const used = []
        const result = []
        let saved = []
        try {
            saved = JSON.parse(cfg.order || "[]")
        } catch (e) {
            saved = []
        }
        if (!Array.isArray(saved))
            saved = []
        for (let s = 0; s < saved.length; ++s) {
            const nm = String(saved[s])
            for (let i = 0; i < n; ++i) {
                if (used[i])
                    continue
                if (appNameOf(i) === nm) {
                    used[i] = true
                    result.push(i)
                    break
                }
            }
        }
        for (let i = 0; i < n; ++i) {
            if (!used[i])
                result.push(i)
        }
        allOrder = result
    }

    function saveOrder() {
        const names = []
        for (let i = 0; i < allOrder.length; ++i)
            names.push(appNameOf(allOrder[i]))
        cfg.order = JSON.stringify(names)
    }

    function rebuildVisible() {
        pager.cancelDrag()
        const q = searchInput.text.trim().toLowerCase()
        const list = []
        for (let i = 0; i < allOrder.length; ++i) {
            const oi = allOrder[i]
            if (q !== "" && root.hasBackend) {
                const it = backend.apps[oi]
                const nm = it && it.name ? String(it.name).toLowerCase() : ""
                const cm = it && it.comment ? String(it.comment).toLowerCase() : ""
                if (nm.indexOf(q) < 0 && cm.indexOf(q) < 0)
                    continue
            }
            list.push(oi)
        }
        visibleOrder = list
        if (selIndex > list.length - 1)
            selIndex = Math.max(0, list.length - 1)
        if (pager.page !== 0)
            pager.page = 0
        else
            pager.rebuildPage()
    }

    function launchAt(i) {
        if (!root.hasBackend || i < 0 || i >= backend.apps.length)
            return
        if (backend.launch(i))
            Qt.quit()
        else
            console.warn("启动失败:", i)
    }

    function moveSel(dx, dy) {
        const n = visibleOrder.length
        if (n === 0)
            return
        const cur = Math.max(0, Math.min(selIndex, n - 1))
        let g = cur + dy * pager.cols + dx
        g = Math.max(0, Math.min(g, n - 1))
        selIndex = g
        const p = Math.floor(g / pager.pageSize)
        if (p !== pager.page)
            pager.goToPage(p)
    }

    Component.onCompleted: {
        console.log("[Tideflow] backend " + (hasBackend ? "已注册，应用数量 = " + backend.apps.length
            : "未注册（请检查 setContextProperty(\"backend\", ...)）"))
        loadOrder()
        rebuildVisible()
        saveOrder()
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

    // ── 玻璃底（铺满窗口，旧版样式）──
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

    // ── 内容（旧版边距）──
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

            onTextChanged: root.rebuildVisible()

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

                Behavior on opacity {
                    NumberAnimation { duration: theme.durFast }
                }
            }

            Keys.onPressed: (e) => {
                if (e.key === Qt.Key_Down) {
                    root.moveSel(0, 1)
                    e.accepted = true
                } else if (e.key === Qt.Key_Up) {
                    root.moveSel(0, -1)
                    e.accepted = true
                } else if (e.key === Qt.Key_Left) {
                    root.moveSel(-1, 0)
                    e.accepted = true
                } else if (e.key === Qt.Key_Right) {
                    root.moveSel(1, 0)
                    e.accepted = true
                } else if (e.key === Qt.Key_PageDown) {
                    pager.stepPage(1)
                    e.accepted = true
                } else if (e.key === Qt.Key_PageUp) {
                    pager.stepPage(-1)
                    e.accepted = true
                } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                    if (root.visibleOrder.length > 0)
                        root.launchAt(root.visibleOrder[root.selIndex])
                    e.accepted = true
                } else if (e.key === Qt.Key_Escape) {
                    Qt.quit()
                    e.accepted = true
                }
            }

            Component.onCompleted: forceActiveFocus()
        }

        // ─────────────── 应用网格区域：屏幕 3/4 宽高、居中，左右翻页 + 拖动换位 ───────────────
        Item {
            id: pager
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            // 列表区域尺寸：屏幕宽高的 gridRatio，且不超过可用区域
            readonly property real areaW: Math.min(width, Math.round(root.width * theme.gridRatio))
            readonly property real areaH: Math.min(height, Math.round(root.height * theme.gridRatio))

            // 列数 / 行数按区域尺寸自动计算
            readonly property int cols: Math.max(1, Math.floor(areaW / theme.cellW))
            readonly property int rows: Math.max(1, Math.floor(areaH / theme.cellH))
            readonly property int pageSize: cols * rows
            readonly property int pageCount: Math.max(1, Math.ceil(root.visibleOrder.length / pageSize))

            property real slideOffset: 0
            property var pageItems: []
            property int page: 0
            property int dragIndex: -1
            property int dropIndex: -1
            property real wheelAcc: 0

            onPageCountChanged: if (page > pageCount - 1) page = pageCount - 1
            onPageChanged: rebuildPage()
            onPageSizeChanged: rebuildPage()

            function rebuildPage() {
                const ps = pageSize
                const start = page * ps
                const end = Math.min(root.visibleOrder.length, start + ps)
                const items = []
                for (let i = start; i < end; ++i) {
                    const oi = root.visibleOrder[i]
                    const it = root.hasBackend ? backend.apps[oi] : null
                    items.push({
                        "slot": i - start,
                        "origin": oi,
                        "name": it && it.name ? String(it.name) : "",
                        "icon": it && it.icon ? String(it.icon) : ""
                    })
                }
                pageItems = items
            }

            function dispSlot(i) {
                if (dragIndex < 0 || dropIndex < 0 || dropIndex === dragIndex || i === dragIndex)
                    return i
                if (dragIndex < dropIndex)
                    return (i > dragIndex && i <= dropIndex) ? i - 1 : i
                return (i >= dropIndex && i < dragIndex) ? i + 1 : i
            }

            function indexAt(x, y) {
                if (x < 0 || y < 0 || x >= pageContent.width || y >= pageContent.height)
                    return -1
                const c = Math.max(0, Math.min(cols - 1, Math.floor(x / theme.cellW)))
                const r = Math.max(0, Math.min(rows - 1, Math.floor(y / theme.cellH)))
                const idx = r * cols + c
                return idx > pageItems.length - 1 ? pageItems.length - 1 : idx
            }

            function beginDrag(slot) {
                dragIndex = slot
                dropIndex = slot
            }

            function cancelDrag() {
                dragIndex = -1
                dropIndex = -1
            }

            function commitDrag(from, to) {
                if (from < 0 || to < 0 || from >= pageItems.length
                    || to >= pageItems.length || from === to) {
                    cancelDrag()
                    return false
                }
                const ps = pageSize
                const gFrom = page * ps + from
                const gTo = page * ps + to
                if (gFrom >= root.visibleOrder.length) {
                    cancelDrag()
                    return false
                }
                const oi = root.visibleOrder[gFrom]
                root.visibleOrder.splice(gFrom, 1)
                root.visibleOrder.splice(gTo, 0, oi)
                root.allOrder.splice(gFrom, 1)
                root.allOrder.splice(gTo, 0, oi)
                root.selIndex = gTo
                root.saveOrder()
                Qt.callLater(function() { pager.finishDrag() })
                return true
            }

            function finishDrag() {
                dragIndex = -1
                dropIndex = -1
                rebuildPage()
            }

            function goToPage(p) {
                p = Math.max(0, Math.min(pageCount - 1, p))
                if (p === page)
                    return
                const dir = p > page ? 1 : -1
                page = p
                slideOffset = dir * width
                pageAnim.start()
            }

            function stepPage(dir) {
                const p = Math.max(0, Math.min(pageCount - 1, page + dir))
                if (p === page)
                    return
                goToPage(p)
                root.selIndex = Math.min(p * pageSize, Math.max(0, root.visibleOrder.length - 1))
            }

            function handleWheel(delta) {
                let d = 0
                if (delta)
                    d = delta.y !== 0 ? delta.y : delta.x
                if (d === 0)
                    return false
                wheelAcc += d
                if (Math.abs(wheelAcc) < 120)
                    return true
                const dir = wheelAcc > 0 ? -1 : 1
                wheelAcc = 0
                stepPage(dir)
                return true
            }

            // 列表区域外（以及图标之间的空白）：左右滑动翻页、滚轮翻页、点击关闭
            MouseArea {
                id: bgMouse
                property real pressX: 0
                property bool swiped: false
                anchors.fill: parent
                onPressed: { pressX = mouseX; swiped = false }
                onReleased: {
                    const dx = mouseX - pressX
                    if (Math.abs(dx) > 60) {
                        swiped = true
                        pager.stepPage(dx < 0 ? 1 : -1)
                    }
                }
                onClicked: if (!swiped) Qt.quit()
                onWheel: (w) => { if (pager.handleWheel(w.angleDelta)) w.accepted = true }
            }

            // 网格本体：居中于列表区域
            Item {
                id: pageContent
                width: pager.cols * theme.cellW
                height: pager.rows * theme.cellH
                x: (pager.width - width) / 2 + pager.slideOffset
                y: (pager.height - height) / 2

                Repeater {
                    model: pager.pageItems

                    delegate: Item {
                        id: cell
                        required property var modelData

                        readonly property int slotIndex: modelData.slot
                        readonly property int originIndex: modelData.origin
                        readonly property string name: modelData.name
                        readonly property string icon: modelData.icon
                        readonly property int dispSlot: pager.dispSlot(slotIndex)
                        readonly property bool isDragSource: pager.dragIndex === slotIndex
                        readonly property bool selected: root.selIndex === pager.page * pager.pageSize + slotIndex
                        readonly property bool hovered: hover.hovered
                        property bool dragMoved: false

                        width: theme.cellW
                        height: theme.cellH
                        x: (dispSlot % pager.cols) * theme.cellW
                        y: Math.floor(dispSlot / pager.cols) * theme.cellH
                        z: isDragSource ? 100 : 0

                        Behavior on x {
                            enabled: !cell.isDragSource
                            NumberAnimation { duration: theme.durBase; easing.type: Easing.OutCubic }
                        }
                        Behavior on y {
                            enabled: !cell.isDragSource
                            NumberAnimation { duration: theme.durBase; easing.type: Easing.OutCubic }
                        }

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 6
                            radius: theme.rCard
                            color: cell.selected ? theme.cardActive
                                : cell.hovered ? theme.cardHover : theme.card
                            border.width: 1
                            border.color: cell.selected ? Qt.rgba(0.04, 0.52, 1.0, 0.45) : theme.stroke
                            scale: cell.hovered ? 1.045 : 1.0
                            opacity: cell.hovered || cell.selected ? 1.0 : 0.94

                            Behavior on scale {
                                NumberAnimation { duration: theme.durFast; easing.type: Easing.OutQuad }
                            }
                            Behavior on color {
                                ColorAnimation { duration: theme.durFast }
                            }
                            Behavior on opacity {
                                NumberAnimation { duration: theme.durFast }
                            }
                        }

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
                                Layout.maximumWidth: theme.cellW - 24
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: false
                            drag.target: root.searching ? null : cell
                            drag.axis: Drag.XAndYAxis
                            drag.minimumX: -theme.cellW
                            drag.maximumX: pageContent.width
                            drag.minimumY: -theme.cellH
                            drag.maximumY: pageContent.height

                            onPressed: {
                                cell.dragMoved = false
                                pager.beginDrag(cell.slotIndex)
                            }
                            onPositionChanged: (mouse) => {
                                if (!drag.active)
                                    return
                                cell.dragMoved = true
                                const p = cell.mapToItem(pageContent, mouse.x, mouse.y)
                                pager.dropIndex = pager.indexAt(p.x, p.y)
                            }
                            onReleased: {
                                if (cell.dragMoved) {
                                    cell.dragMoved = false
                                    if (!pager.commitDrag(cell.slotIndex, pager.dropIndex)) {
                                        cell.x = Qt.binding(function() {
                                            return (cell.dispSlot % pager.cols) * theme.cellW
                                        })
                                        cell.y = Qt.binding(function() {
                                            return Math.floor(cell.dispSlot / pager.cols) * theme.cellH
                                        })
                                    }
                                } else {
                                    pager.cancelDrag()
                                    root.launchAt(cell.originIndex)
                                }
                            }
                            onCanceled: {
                                pager.cancelDrag()
                                cell.dragMoved = false
                                cell.x = Qt.binding(function() {
                                    return (cell.dispSlot % pager.cols) * theme.cellW
                                })
                                cell.y = Qt.binding(function() {
                                    return Math.floor(cell.dispSlot / pager.cols) * theme.cellH
                                })
                            }
                            onWheel: (w) => { if (pager.handleWheel(w.angleDelta)) w.accepted = true }
                        }

                        HoverHandler { id: hover }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: root.visibleOrder.length === 0
                text: root.hasBackend ? "没有匹配的应用" : "未注册 backend"
                font.pixelSize: 15
                color: theme.inkDim
            }

            NumberAnimation {
                id: pageAnim
                target: pager
                property: "slideOffset"
                to: 0
                duration: 260
                easing.type: Easing.OutCubic
            }
        }

        // ─────────────── 页码圆点 + 左右翻页 ───────────────
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 12
            visible: pager.pageCount > 1

            Rectangle {
                width: 26
                height: 26
                radius: 13
                color: prevArea.containsMouse ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(0, 0, 0, 0.05)
                opacity: pager.page > 0 ? 1.0 : 0.35

                Behavior on opacity {
                    NumberAnimation { duration: theme.durFast }
                }

                Text {
                    anchors.centerIn: parent
                    text: "‹"
                    font.pixelSize: 16
                    color: theme.ink
                }

                MouseArea {
                    id: prevArea
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: pager.page > 0
                    onClicked: pager.stepPage(-1)
                }
            }

            Row {
                spacing: 6

                Repeater {
                    model: pager.pageCount

                    delegate: Item {
                        id: dot
                        required property var modelData
                        readonly property int pageIndex: modelData

                        width: 20
                        height: 20

                        Rectangle {
                            anchors.centerIn: parent
                            width: 8
                            height: 8
                            radius: 4
                            color: dot.pageIndex === pager.page ? theme.accent : Qt.rgba(0, 0, 0, 0.18)

                            Behavior on color {
                                ColorAnimation { duration: theme.durFast }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                pager.goToPage(dot.pageIndex)
                                root.selIndex = Math.min(dot.pageIndex * pager.pageSize,
                                    Math.max(0, root.visibleOrder.length - 1))
                            }
                        }
                    }
                }
            }

            Rectangle {
                width: 26
                height: 26
                radius: 13
                color: nextArea.containsMouse ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(0, 0, 0, 0.05)
                opacity: pager.page < pager.pageCount - 1 ? 1.0 : 0.35

                Behavior on opacity {
                    NumberAnimation { duration: theme.durFast }
                }

                Text {
                    anchors.centerIn: parent
                    text: "›"
                    font.pixelSize: 16
                    color: theme.ink
                }

                MouseArea {
                    id: nextArea
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: pager.page < pager.pageCount - 1
                    onClicked: pager.stepPage(1)
                }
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
}
