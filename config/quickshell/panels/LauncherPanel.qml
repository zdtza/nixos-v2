pragma ComponentBehavior: Bound

// Application launcher drawer, opened from the 4-square bar button or Super+Space.
// With `mode: "power"` it is the power menu instead, opened by the power button;
// with `mode: "system"` it is the system menu (rebuild, update, recording), Super+Alt+Space.
import QtQuick
import Quickshell
import "../components/panels"
import "../components/primitives"
import "../services"

Item {
    id: root

    readonly property bool opened: PanelService.activePanel === root
    readonly property bool requiresKeyboardFocus: true
    // "apps" lists applications; "power" lists session actions (power menu);
    // "system" lists system actions (system menu).
    property string mode: "apps"
    readonly property bool isPower: root.mode === "power"
    readonly property bool isLauncher: root.mode === "apps"
    readonly property var sourceEntries: root.isPower ? LauncherService.powerEntries
        : root.mode === "system" ? LauncherService.systemEntries
        : LauncherService.entries

    property int currentIndex: 0
    property string query: ""
    property int searchCursorPosition: 0

    // Mounted in the bar window while this panel is active; the bar window owns
    // keyboard focus, so the search box in the drawer only mirrors this input.
    readonly property Component keyboardProxy: searchProxy

    implicitHeight: PanelService.barItemHeight

    // --- application results ---
    readonly property var results: {
        const tokens = root.query.toLowerCase().split(" ").filter(token => token !== "");
        if (tokens.length === 0) {
            return root.sourceEntries;
        }
        const matches = [];
        for (const item of root.sourceEntries) {
            let tier = 0;
            for (const token of tokens) {
                const tokenTier = LauncherService.matchTier(item, token);
                if (tokenTier === -1) {
                    tier = -1;
                    break;
                }
                tier = Math.max(tier, tokenTier);
            }
            if (tier !== -1)
                matches.push({ item, tier,
                    popularity: LauncherService.popularity(String(item.entry.id ?? "")) });
        }
        // Name matches (prefix or substring) come first, then fuzzy name matches,
        // then category/description matches; within each, the most opened apps
        // lead, so "code" finds VS Code before a rarely used "Codecs".
        const group = tier => tier <= 1 ? 0 : tier - 1;
        const found = matches.sort((a, b) => group(a.tier) - group(b.tier)
            || b.popularity - a.popularity
            || a.tier - b.tier
            || a.item.entry.name.localeCompare(b.item.entry.name)).map(match => match.item);
        return found.length > 0 || !root.isLauncher || LauncherService.entries.length === 0
            ? found : LauncherService.fallbackResults(root.query);
    }

    readonly property var selectedItem: root.results[root.currentIndex] ?? null

    // --- interaction ---
    function itemLoading(item: var): bool {
        return !!item && !item.isFallback && !item.isPower
            && LauncherService.isLaunching(item.entry.id);
    }

    function moveSelection(offset: int): void {
        if (root.results.length === 0) {
            root.currentIndex = -1;
            return;
        }
        const step = offset < 0 ? -1 : 1;
        let index = root.currentIndex + step;
        while (index >= 0 && index < root.results.length) {
            if (!root.itemLoading(root.results[index])) {
                root.currentIndex = index;
                appList.positionViewAtIndex(index, ListView.Contain);
                return;
            }
            index += step;
        }
    }

    function activate(item: var): void {
        if (!item || root.itemLoading(item))
            return;
        if (item.isPower)
            Quickshell.execDetached(item.command);
        else if (item.isFallback)
            LauncherService.launchDetached(item.command, "");
        else
            LauncherService.launch(item.entry);
        PanelService.close(root);
    }

    onOpenedChanged: {
        root.query = "";
        root.searchCursorPosition = 0;
        root.currentIndex = root.results.findIndex(item => !root.itemLoading(item));
        if (root.opened)
            Qt.callLater(() => appList.positionViewAtBeginning());
    }
    onResultsChanged: {
        PanelService.hoverSelectReady = false;
        PanelService.hoverArmPosition = null;
        root.currentIndex = root.results.findIndex(item => !root.itemLoading(item));
    }

    Component {
        id: searchProxy

        TextInput {
            id: proxyInput

            focus: true
            text: root.query

            onTextEdited: root.query = text
            onCursorPositionChanged: {
                if (activeFocus)
                    root.searchCursorPosition = cursorPosition;
            }
            onActiveFocusChanged: {
                if (activeFocus)
                    cursorPosition = root.searchCursorPosition;
            }

            Connections {
                target: root
                function onQueryChanged(): void {
                    if (proxyInput.text !== root.query)
                        proxyInput.text = root.query;
                }
                function onSearchCursorPositionChanged(): void {
                    if (proxyInput.cursorPosition !== root.searchCursorPosition)
                        proxyInput.cursorPosition = root.searchCursorPosition;
                }
            }

            Keys.onEscapePressed: PanelService.close(root)
            Keys.onDownPressed: root.moveSelection(1)
            Keys.onUpPressed: root.moveSelection(-1)
            Keys.onReturnPressed: root.activate(root.selectedItem)
            Keys.onEnterPressed: root.activate(root.selectedItem)
            Keys.onPressed: event => {
                if (event.key === Qt.Key_C && event.modifiers === Qt.ControlModifier) {
                    root.query = "";
                    event.accepted = true;
                }
            }
        }
    }


    Drawer {
        id: panel

        anchorItem: root
        fixedAlignment: "center"
        centeredVertically: true
        contentMargins: 0
        contentSpacing: 0
        panelWidth: root.isLauncher ? 420 : 350
        // Search plus exactly nine application rows, or every power or system
        // action (64px rows, 4px spacing).
        readonly property int rowCount: root.isLauncher ? 9 : root.sourceEntries.length
        panelHeight: Math.min(16 + searchBox.height + 12 + panel.rowCount * 68 - 4 + 16,
            (panel.screen?.height ?? 800)
            - PanelService.panelBarInset - PanelService.panelGap * 2)

        Item {
            width: parent.width
            height: panel.panelHeight

            // --- search ---
            Item {
                id: searchBox
                anchors {
                    top: parent.top; topMargin: 16
                    left: parent.left; right: parent.right
                    leftMargin: 40; rightMargin: 40
                }
                height: 44
                Item {
                    anchors {
                        left: parent.left
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                    }
                    height: 32
                    clip: true

                    ShellText {
                        id: queryText
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.query
                        size: 15
                    }

                    TextMetrics {
                        id: cursorMetrics
                        font: queryText.font
                        text: root.query.slice(0, root.searchCursorPosition)
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        x: cursorMetrics.advanceWidth
                        width: 1
                        height: 18
                        color: Theme.base05
                    }

                    ShellText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.query === ""
                        x: 2
                        text: "Search items"
                        color: Theme.textSecondary
                        size: 15
                    }
                }
            }

            // --- lists ---
            Item {
                anchors {
                    top: searchBox.bottom; bottom: parent.bottom
                    left: parent.left; right: parent.right
                    topMargin: 12
                    bottomMargin: 16
                }

                ListView {
                    id: appList
                    anchors.fill: parent
                    model: root.results
                    currentIndex: -1
                    clip: true
                    spacing: 4
                    boundsBehavior: Flickable.StopAtBounds
                    maximumFlickVelocity: 12000

                    FastScroll { view: appList }

                    delegate: Rectangle {
                        id: row

                        required property var modelData
                        required property int index
                        readonly property bool current: index === root.currentIndex

                        width: ListView.view.width
                        height: 64
                        color: row.current ? Theme.selectionFill : "transparent"

                        readonly property bool rowLaunching: root.itemLoading(row.modelData)

                        Image {
                            id: rowIcon
                            anchors { left: parent.left; leftMargin: 28; verticalCenter: parent.verticalCenter }
                            width: 32
                            height: 32
                            visible: !LauncherService.glyphOf(row.modelData.entry)
                            opacity: row.rowLaunching ? 0.35 : 1
                            source: row.modelData.entry.icon
                                ? Quickshell.iconPath(row.modelData.entry.icon, true) : ""
                            sourceSize.width: 64
                            sourceSize.height: 64
                            asynchronous: true
                            smooth: true
                        }

                        ShellText {
                            anchors.centerIn: rowIcon
                            visible: LauncherService.glyphOf(row.modelData.entry) !== ""
                            text: LauncherService.glyphOf(row.modelData.entry)
                            size: 22
                        }

                        Spinner {
                            anchors.centerIn: rowIcon
                            size: 24
                            visible: row.rowLaunching
                            selfDriven: false
                            angle: LauncherService.spinnerAngle
                        }

                        ShellText {
                            anchors {
                                left: rowIcon.right; leftMargin: 18
                                right: parent.right; rightMargin: 28
                                verticalCenter: parent.verticalCenter
                            }
                            textFormat: Text.PlainText
                            text: row.modelData.entry.name
                            opacity: row.rowLaunching ? 0.5 : 1
                            elide: Text.ElideRight
                            size: 15
                        }

                        HoverHandler {
                            enabled: !row.rowLaunching
                            cursorShape: Qt.PointingHandCursor
                            onPointChanged: if (PanelService.hoverSelectReady)
                                root.currentIndex = row.index
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: !row.rowLaunching
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.activate(row.modelData)
                        }
                    }
                }

                Column {
                    anchors.centerIn: parent
                    visible: root.results.length === 0
                    spacing: 10

                    ShellText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: LauncherService.entries.length > 0
                        text: "󰈉" // nf-md-eye_off
                        color: Theme.textSecondary
                        size: 28
                    }

                    ShellText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: LauncherService.entries.length === 0 ? "LOADING APPLICATIONS…" : "NO MATCHES"
                        color: Theme.textSecondary
                        font.letterSpacing: 1
                        size: 12
                    }
                }

            }

        }
    }
}
