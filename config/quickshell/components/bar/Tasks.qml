// Background NixOS rebuild/update jobs (TaskService): each fades in while
// its job is around, pulsing while it runs, then solid (red on failure) once it ends.
// Clicking opens its terminal; right-clicking a finished one clears it.
import QtQuick
import "../../services"

Row {
    id: root

    // Placed after the clock, so slots carry their gap on the side away from it.
    property bool mirrored: true

    Repeater {
        model: TaskService.tasks

        QuickToggleSlot {
            id: slot

            required property var modelData
            readonly property string taskState: TaskService.stateOf(modelData.name)

            gapBefore: !root.mirrored
            shown: taskState !== ""
            opacity: shown ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: PanelService.slideDuration; easing.type: Easing.OutCubic }
            }

            QuickToggleButton {
                id: button

                icon: slot.modelData.icon
                active: true
                activeColor: slot.taskState === "failed" ? Theme.base08 : Theme.textPrimary
                rightClickable: true
                onClicked: TaskService.open(slot.modelData.name)
                onRightClicked: {
                    if (slot.taskState !== "running")
                        TaskService.dismiss(slot.modelData.name);
                }

                SequentialAnimation on opacity {
                    running: slot.taskState === "running"
                    loops: Animation.Infinite
                    alwaysRunToEnd: true
                    NumberAnimation { to: 0.35; duration: 900; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine }
                }
            }
        }
    }
}
