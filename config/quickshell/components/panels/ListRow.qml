import QtQuick
import "../primitives"
import "../../services"
import "../.."

// Selectable panel list row: icon, title over an optional subtitle, and a
// trailing status glyph that the row's action buttons replace while selected.
Rectangle {
    id: root

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property string trailingIcon: ""
    property real iconSize: 16
    // Fixed icon slot so glyphs of different widths keep titles aligned; 0 uses the glyph's own width.
    property real iconWidth: 0
    property real titleSize: 12
    property int titleWeight: Font.Normal
    property real titleLeftMargin: 10
    // Keyboard/hover selection: outline and visible actions.
    property bool selected: false
    // Applied choice (e.g. the default audio device): fill.
    property bool current: false
    // Also fill the selection, for lists that never mark a current row.
    property bool selectionFill: false
    property bool clickable: true
    // Hides the row's own content and highlight so an overlay can take over the row in place.
    property bool contentHidden: false
    default property alias actions: actionRow.data
    property alias overlay: overlaySlot.data

    signal activated()
    // The pointer moved onto the row once hover-select is armed.
    signal hoverSelected()

    readonly property bool highlighted: selected && !contentHidden
    // Row only counts children that are themselves visible, so this is true
    // when at least one action applies to this row.
    readonly property bool hasActions: actionRow.implicitWidth > 0
    readonly property bool showActions: selected && hasActions

    width: parent ? parent.width : 0
    height: 48
    radius: PanelService.rounding
    // Matches OptionButton: selection outlines, the applied choice fills.
    color: mouseArea.pressed && !contentHidden ? Utils.alpha(Theme.base05, 0.22)
        : current || (selectionFill && highlighted) ? Theme.selectionFill
        : "transparent"
    border.width: highlighted ? 1 : 0
    border.color: Theme.selectionBorder

    HoverHandler {
        onHoveredChanged: if (hovered && PanelService.hoverSelectReady && !root.contentHidden)
            root.hoverSelected()
    }

    Item {
        anchors.fill: parent
        visible: !root.contentHidden

        ShellText {
            id: iconText
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            width: root.iconWidth > 0 ? root.iconWidth : implicitWidth
            horizontalAlignment: Text.AlignHCenter
            text: root.icon
            size: root.iconSize
        }

        Column {
            anchors.left: iconText.right
            anchors.leftMargin: root.titleLeftMargin
            anchors.right: root.showActions ? actionRow.left
                : trailingText.visible ? trailingText.left : parent.right
            anchors.rightMargin: root.showActions || trailingText.visible ? 8 : 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            ShellText {
                width: parent.width
                text: root.title
                size: root.titleSize
                font.weight: root.titleWeight
                elide: Text.ElideRight
            }

            ShellText {
                width: parent.width
                visible: text !== ""
                text: root.subtitle
                color: Theme.textSecondary
                size: 11
                elide: Text.ElideRight
            }
        }

        Row {
            id: actionRow
            z: 2
            // Hidden with opacity, not visible, so hasActions can still see
            // which buttons apply while the row is not selected.
            opacity: root.showActions ? 1 : 0
            enabled: root.showActions
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
        }

        ShellText {
            id: trailingText
            visible: text !== "" && !root.showActions
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            text: root.trailingIcon
            color: Theme.textSecondary
            size: 12
        }

        MouseArea {
            id: mouseArea
            anchors.fill: parent
            z: 1
            enabled: root.clickable
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.activated()
        }
    }

    Item {
        id: overlaySlot
        anchors.fill: parent
    }
}
