import QtQuick
import "../primitives"
import "../../services"

// Icon-only control inside a QuickToggleSlot.
Item {
    id: root

    property string icon: ""
    property bool active: false
    property color activeColor: Theme.textPrimary
    property color inactiveColor: Theme.textSecondary
    property real iconSize: 14

    // Off: right-click acts like left-click. On: it emits rightClicked instead.
    property bool rightClickable: false

    signal clicked()
    signal rightClicked()

    anchors.fill: parent

    HoverUnderline {
        shown: mouseArea.containsMouse
    }

    ShellText {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -1
        text: root.icon
        color: root.active ? root.activeColor : root.inactiveColor
        size: root.iconSize

        Behavior on color { ColorAnimation { duration: 120 } }
    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (root.rightClickable && mouse.button === Qt.RightButton)
                root.rightClicked();
            else
                root.clicked();
        }
    }
}
