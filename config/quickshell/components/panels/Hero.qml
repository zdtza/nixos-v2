import QtQuick
import "../primitives"
import "../../services"

// Shared panel heading: icon, title/status labels, optional trailing control.
// A refreshable hero's icon is a refresh button: clicking starts a refresh,
// the icon pulses while it runs, and clicking again stops it.
Item {
    id: root

    property string icon: ""
    property real iconSize: 20
    property string title: ""
    property string status: ""
    property real trailingMargin: 14
    property bool refreshable: false
    property bool refreshing: false
    default property alias trailingData: trailingSlot.data
    readonly property alias statusLabel: statusText

    signal refreshRequested()
    signal stopRequested()

    implicitHeight: Math.max(heroIcon.implicitHeight, labels.implicitHeight, trailingSlot.implicitHeight)

    ShellText {
        id: heroIcon
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: root.icon
        size: root.iconSize

        SequentialAnimation on opacity {
            running: root.refreshing
            loops: Animation.Infinite
            onRunningChanged: if (!running) heroIcon.opacity = 1
            NumberAnimation { to: 0.3; duration: 700; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.refreshable
            cursorShape: Qt.PointingHandCursor
            onClicked: root.refreshing ? root.stopRequested() : root.refreshRequested()
        }
    }

    Column {
        id: labels
        anchors.left: heroIcon.right
        anchors.leftMargin: 14
        anchors.right: trailingSlot.left
        anchors.rightMargin: root.trailingMargin
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        ShellText {
            width: parent.width
            text: root.title
            size: 15
            font.bold: true
            elide: Text.ElideRight
        }

        ShellText {
            id: statusText
            width: parent.width
            text: root.status
            color: Theme.textSecondary
            size: 11
            font.bold: true
            font.letterSpacing: 1.2
            elide: Text.ElideRight
        }
    }

    Item {
        id: trailingSlot
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: childrenRect.width
        implicitHeight: childrenRect.height
    }
}
