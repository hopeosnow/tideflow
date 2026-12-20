import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import QtCore

ApplicationWindow {
    id: root
    visible: true
    visibility: Window.FullScreen
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    title: "Tideflow"

    // ─────────────────────────────── 主题（设计令牌）───────────────────────────────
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

        // 弹窗令牌：白色打底 + 浅蓝点缀（沿用 hde 旧版配色）
        readonly property color popupBg: Qt.rgba(1, 1, 1, 0.90)
        readonly property color popupStroke: Qt.rgba(0.55, 0.78, 1.0, 0.60)
        readonly property color lightBlue: "#8ccbff"
        readonly property color lightBlueHover: "#6fb9ff"
        readonly property int rPopup: 20
        readonly property int durPop: 200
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
        property string hidden: "[]"     // 已从启动器移除的应用名（JSON 数组）
    }

    // ─────────────────────────────── 数据 ───────────────────────────────
    readonly property bool hasBackend: typeof backend !== "undefined"

    // 缓存 backend.apps：Q_PROPERTY 每次读取都会让 C++ 重建整个 QVariantList，
    // 绝不能放进循环里反复访问
    property var rawApps: []

    // 已从启动器移除的应用名
    property var hiddenNames: []

    property var allOrder: []
    property var visibleOrder: []
    property int selIndex: 0
    readonly property bool searching: searchInput.text.trim().length > 0

    // 移除确认弹窗状态
    property bool confirmOpen: false
    property int confirmOrigin: -1
    property string confirmName: ""

    onConfirmOpenChanged: {
        Qt.callLater(function() {
            if (root.confirmOpen)
                confirmLayer.forceActiveFocus()
            else
                searchInput.forceActiveFocus()
        })
    }

    onActiveChanged: {
        if (!active)
            Qt.quit()
    }

    function appNameOf(i) {
        if (!root.hasBackend)
            return ""
        const it = rawApps[i]
        return it && it.name ? String(it.name) : ""
    }

    function loadHidden() {
        let arr = []
        try {
            arr = JSON.parse(cfg.hidden || "[]")
        } catch (e) {
            arr = []
        }
        if (!Array.isArray(arr))
            arr = []
        hiddenNames = arr
    }

    function isHidden(name) {
        return hiddenNames.indexOf(name) >= 0
    }

    function loadOrder() {
        if (!root.hasBackend) {
            allOrder = []
            return
        }
        const n = rawApps.length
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

    // 打开确认弹窗
    function askRemove(origin) {
        const nm = appNameOf(origin)
        if (!nm)
            return
        confirmOrigin = origin
        confirmName = nm
        confirmOpen = true
    }

    // 确认后真正移除
    function confirmRemove() {
        const origin = confirmOrigin
        confirmOpen = false
        confirmOrigin = -1
        if (origin >= 0)
            removeApp(origin)
    }

    // 从启动器移除：写进 hidden 持久化，并从可见列表摘掉（尽量停在当前页）
    function removeApp(origin) {
        const nm = appNameOf(origin)
        if (!nm)
            return
        if (hiddenNames.indexOf(nm) < 0) {
            const next = hiddenNames.slice()
            next.push(nm)
            hiddenNames = next
        }
        cfg.hidden = JSON.stringify(hiddenNames)

        const idx = visibleOrder.indexOf(origin)
        if (idx >= 0) {
            visibleOrder.splice(idx, 1)
            visibleOrder = visibleOrder.slice()
        }
        if (selIndex > visibleOrder.length - 1)
            selIndex = Math.max(0, visibleOrder.length - 1)
        if (pager.page > pager.pageCount - 1)
            pager.page = pager.pageCount - 1
        else
            pager.rebuildPage()
    }

    function rebuildVisible() {
        pager.cancelDrag()
        const q = searchInput.text.trim().toLowerCase()
        const list = []
        for (let i = 0; i < allOrder.length; ++i) {
            const oi = allOrder[i]
            if (isHidden(appNameOf(oi)))
                continue
            if (q !== "" && root.hasBackend) {
                const it = rawApps[oi]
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
        if (!root.hasBackend || i < 0 || i >= rawApps.length)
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
        if (hasBackend)
            rawApps = backend.apps
        console.log("[Tideflow] backend " + (hasBackend ? "已注册，应用数量 = " + rawApps.length
            : "未注册（请检查 setContextProperty(\"backend\", ...)）"))
        loadHidden()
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

    // ── 主界面层（玻璃底 + 内容）：弹窗/菜单打开时整体模糊用 ──
    Item {
        id: mainLayer
        anchors.fill: parent
        z: 0

        // ── 玻璃底（铺满窗口，旧版样式）──
        Rectangle {
            id: glass
            anchors.fill: parent
            radius: theme.rWindow
            color: theme.glass
            border.width: 1
            border.color: theme.stroke
            clip: true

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
                        const it = root.hasBackend ? rawApps[oi] : null
                        items.push({
                            "slot": i - start,
                            "origin": oi,
                            "name": it && it.name ? String(it.name) : "",
                            "icon": it && it.icon ? String(it.icon) : ""
                        })
                    }
                    pageItems = items
                }

                // base 为「当前显示槽位」，拖动过程中按 dragIndex/dropIndex 计算临时偏移
                function dispSlot(base) {
                    if (dragIndex < 0 || dropIndex < 0 || dragIndex === dropIndex || base === dragIndex)
                        return base
                    if (dragIndex < dropIndex)
                        return (base > dragIndex && base <= dropIndex) ? base - 1 : base
                    return (base >= dropIndex && base < dragIndex) ? base + 1 : base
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

                    // 清掉拖拽态，再整体重新赋值数组以触发绑定刷新（splice 是原地修改，不会通知 QML）
                    dragIndex = -1
                    dropIndex = -1
                    root.visibleOrder = root.visibleOrder.slice()
                    root.allOrder = root.allOrder.slice()
                    root.selIndex = gTo

                    // 延后写配置，避免松手瞬间同步落盘造成卡顿
                    Qt.callLater(function() { root.saveOrder() })
                    return true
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

                            readonly property int originIndex: modelData.origin
                            readonly property string name: modelData.name
                            readonly property string icon: modelData.icon

                            // 显示槽位直接从 visibleOrder 推导：重排后不用重建 delegate，
                            // 位置绑定自动刷新并由 Behavior 平滑过渡
                            readonly property int baseSlot: root.visibleOrder.indexOf(originIndex)
                                - pager.page * pager.pageSize
                            readonly property int dispSlot: pager.dispSlot(baseSlot)
                            readonly property bool isDragSource: pager.dragIndex === baseSlot
                            readonly property bool selected: root.selIndex
                                === pager.page * pager.pageSize + baseSlot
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

                            // 右键菜单（在拖动 MouseArea 下面：拖动区只接受左键，右键会落到这里）
                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.RightButton
                                onClicked: (mouse) => {
                                    root.selIndex = pager.page * pager.pageSize + cell.baseSlot
                                    const p = cell.mapToItem(root.contentItem, mouse.x, mouse.y)
                                    ctxMenu.x = p.x
                                    ctxMenu.y = p.y
                                    ctxMenu.originIndex = cell.originIndex
                                    ctxMenu.open()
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
                                    pager.beginDrag(cell.baseSlot)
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
                                        pager.commitDrag(cell.baseSlot, pager.dropIndex)
                                        // 拖动会打断 x/y 绑定，松手后恢复绑定（Behavior 会动画到新槽位）
                                        cell.x = Qt.binding(function() {
                                            return (cell.dispSlot % pager.cols) * theme.cellW
                                        })
                                        cell.y = Qt.binding(function() {
                                            return Math.floor(cell.dispSlot / pager.cols) * theme.cellH
                                        })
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
    }

    // ─────────────── 右键菜单（白底 + 浅蓝描边 + 圆角 + 淡入）───────────────
    Menu {
        id: ctxMenu
        property int originIndex: -1
        width: 200

        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: theme.durFast }
        }
        exit: Transition {
            NumberAnimation { property: "opacity"; from: 1.0; to: 0.0; duration: theme.durFast }
        }

        background: Rectangle {
            implicitWidth: 200
            implicitHeight: 40
            radius: theme.rPopup
            color: theme.popupBg
            border.width: 1
            border.color: theme.popupStroke
        }

        MenuItem {
            id: itemOpen
            text: "打开"
            background: Rectangle {
                implicitHeight: 34
                radius: 10
                color: itemOpen.hovered ? Qt.rgba(0.55, 0.78, 1.0, 0.25) : "transparent"
            }
            onTriggered: root.launchAt(ctxMenu.originIndex)
        }

        MenuItem {
            id: itemGpu
            text: "以独立显卡启动"
            background: Rectangle {
                implicitHeight: 34
                radius: 10
                color: itemGpu.hovered ? Qt.rgba(0.55, 0.78, 1.0, 0.25) : "transparent"
            }
            onTriggered: {
                // 按要求先占位，不接后端。
                // 以后接：backend.launchWithGpu(index)，在 C++ 里给 QProcess
                // 设置环境变量 __NV_PRIME_RENDER_OFFLOAD=1 / __GLX_VENDOR_LIBRARY_NAME=nvidia
                console.log("[Tideflow] 独立显卡启动（未接入）:", ctxMenu.originIndex)
            }
        }

        MenuSeparator { }

        MenuItem {
            id: itemRemove
            text: "从启动器移除"
            background: Rectangle {
                implicitHeight: 34
                radius: 10
                color: itemRemove.hovered ? Qt.rgba(0.55, 0.78, 1.0, 0.25) : "transparent"
            }
            onTriggered: root.askRemove(ctxMenu.originIndex)
        }
    }

    // ─────────────── 菜单打开时的背景模糊层 ───────────────
    Item {
        id: menuBlurLayer
        anchors.fill: parent
        z: 90
        visible: ctxMenu.opened || menuBlur.opacity > 0.001

        MultiEffect {
            id: menuBlur
            anchors.fill: parent
            source: mainLayer
            blurEnabled: true
            blur: 1.0
            blurMax: 32
            opacity: ctxMenu.opened ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: theme.durFast }
            }
        }
    }

    // ─────────────── 移除确认（模态弹窗：白底 + 浅蓝 + 背景模糊 + 圆角 + 弹出动画）───────────────
    Item {
        id: confirmLayer
        anchors.fill: parent
        z: 100
        visible: root.confirmOpen || confirmCard.opacity > 0.001

        Keys.onPressed: (e) => {
            if (e.key === Qt.Key_Escape) {
                root.confirmOpen = false
                e.accepted = true
            } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                root.confirmRemove()
                e.accepted = true
            }
        }

        // 背景模糊：把主界面层抓成纹理实时高斯模糊
        MultiEffect {
            anchors.fill: parent
            source: mainLayer
            blurEnabled: true
            blur: 1.0
            blurMax: 32
            opacity: root.confirmOpen ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: theme.durPop }
            }
        }

        // 白色薄雾遮罩（旧版奶白半透明），点击空白取消
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(1, 1, 1, 0.30)
            opacity: root.confirmOpen ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: theme.durPop }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: root.confirmOpen = false
            }
        }

        // 卡片：白色打底 + 浅蓝描边 + 圆角
        Rectangle {
            id: confirmCard
            anchors.centerIn: parent
            width: 380
            height: dialogLayout.implicitHeight + 40
            radius: theme.rPopup
            color: theme.popupBg
            border.width: 1
            border.color: theme.popupStroke

            opacity: root.confirmOpen ? 1 : 0
            scale: root.confirmOpen ? 1 : 0.92

            Behavior on opacity {
                NumberAnimation { duration: theme.durPop; easing.type: Easing.OutCubic }
            }
            Behavior on scale {
                NumberAnimation { duration: theme.durPop; easing.type: Easing.OutCubic }
            }

            transform: Translate {
                y: root.confirmOpen ? 0 : 14
                Behavior on y {
                    NumberAnimation { duration: theme.durPop; easing.type: Easing.OutCubic }
                }
            }

            // 内侧高光（和玻璃底同款做法）
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: parent.radius - 1
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.55) }
                    GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.10) }
                    GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.04) }
                }
            }

            // 吞掉卡片上的点击，避免穿透到遮罩
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
            }

            ColumnLayout {
                id: dialogLayout
                anchors.fill: parent
                anchors.margins: 20
                spacing: 6

                Text {
                    text: "移除应用"
                    font.pixelSize: 17
                    font.weight: Font.DemiBold
                    color: theme.ink
                }

                Text {
                    Layout.fillWidth: true
                    text: "确定要从启动器移除「" + root.confirmName + "」吗？"
                    font.pixelSize: 13
                    color: theme.inkDim
                    wrapMode: Text.Wrap
                }

                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    Layout.topMargin: 8
                    spacing: 10

                    // 取消：白底 + 浅蓝描边
                    Rectangle {
                        width: 86
                        height: 34
                        radius: 10
                        color: cancelArea.containsMouse ? Qt.rgba(0.55, 0.78, 1.0, 0.20) : Qt.rgba(1, 1, 1, 0.70)
                        border.width: 1
                        border.color: cancelArea.containsMouse ? theme.lightBlue : theme.popupStroke

                        Behavior on color {
                            ColorAnimation { duration: theme.durFast }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "取消"
                            font.pixelSize: 13
                            color: theme.ink
                        }

                        MouseArea {
                            id: cancelArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.confirmOpen = false
                        }
                    }

                    // 移除：浅蓝
                    Rectangle {
                        width: 86
                        height: 34
                        radius: 10
                        color: removeArea.containsMouse ? theme.lightBlueHover : theme.lightBlue

                        Behavior on color {
                            ColorAnimation { duration: theme.durFast }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "移除"
                            font.pixelSize: 13
                            color: "white"
                        }

                        MouseArea {
                            id: removeArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.confirmRemove()
                        }
                    }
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