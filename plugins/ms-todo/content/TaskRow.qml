import QtQuick

// One task: a round checkbox, the title, and a due-date capsule. Clicking the
// checkbox ticks the task off in Microsoft To Do (or reopens a ticked one);
// clicking anywhere else on the row opens it (opened(): the details pane, or
// the email in Outlook for a flagged email).
Item {
    id: row

    property var st
    property var task: ({})
    property real s: 1
    property bool busy: false
    property string dueText: ""
    property bool overdue: false
    property bool dueToday: false
    signal toggled()
    signal opened()

    readonly property bool done: !!task.done
    readonly property bool high: task.importance === "high"
    readonly property string remind: task.reminder || ""
    function remindLabel() {
        if (!remind) return "";
        const d = new Date(remind);
        const today = new Date(); today.setHours(0, 0, 0, 0);
        const day = new Date(d); day.setHours(0, 0, 0, 0);
        const n = Math.round((day - today) / 86400000);
        const t = Qt.formatTime(d, "HH:mm");
        return n === 0 ? "Today " + t : n === 1 ? "Tomorrow " + t : n === -1 ? "Yesterday " + t
             : Qt.formatDate(d, "d MMM") + " " + t;
    }
    implicitHeight: Math.max(22 * s, textCol.implicitHeight) + 14 * s

    // hover wash
    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: -8 * row.s
        anchors.rightMargin: -8 * row.s
        radius: row.st.rowRadius * row.s
        color: hit.containsMouse || boxHit.containsMouse ? row.st.fill : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    // round checkbox
    Item {
        id: box
        anchors.verticalCenter: parent.verticalCenter
        width: 20 * row.s
        height: width
        opacity: row.busy ? 0.55 : 1

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: row.done ? row.st.accent : "transparent"
            border.width: row.done ? 0 : Math.max(1.5, 1.7 * row.s)
            border.color: boxHit.containsMouse ? row.st.accent : (row.high ? row.st.danger : row.st.ring)
            Behavior on color { ColorAnimation { duration: 160 } }
            Behavior on border.color { ColorAnimation { duration: 120 } }
        }
        Icon {
            anchors.centerIn: parent
            text: "check"
            size: 15 * row.s
            color: row.st.accentInk
            scale: row.done ? 1 : 0.4
            opacity: row.done ? 1 : 0
            Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
    }

    Column {
        id: textCol
        anchors.left: box.right
        anchors.leftMargin: 12 * row.s
        anchors.right: chip.visible ? chip.left : parent.right
        anchors.rightMargin: chip.visible ? 10 * row.s : 0
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2 * row.s
    Text {
        id: label
        width: parent.width
        text: row.task.title || ""
        color: row.done ? row.st.ink3 : row.st.ink
        font.family: row.st.font
        font.pixelSize: 14 * row.s
        font.strikeout: row.done
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        elide: Text.ElideRight
        lineHeight: 1.08
        Behavior on color { ColorAnimation { duration: 160 } }
    }
    Row {
        visible: row.remind !== "" && !row.done
        spacing: 3 * row.s
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            text: "notifications"
            size: 12 * row.s
            color: row.st.ink3
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: row.remindLabel()
            color: row.st.ink3
            font.family: row.st.font
            font.pixelSize: 11.5 * row.s
        }
    }
    }

    // due capsule
    Rectangle {
        id: chip
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: row.dueText.length > 0 && !row.done
        height: 20 * row.s
        width: chipText.implicitWidth + 16 * row.s
        radius: height / 2
        color: row.overdue ? row.st.soft(row.st.danger, row.st.dark ? 0.24 : 0.14)
             : row.dueToday ? row.st.soft(row.st.accent, row.st.dark ? 0.26 : 0.14) : row.st.fill
        Text {
            id: chipText
            anchors.centerIn: parent
            text: row.dueText
            color: row.overdue ? row.st.dangerText : row.dueToday ? row.st.accentText : row.st.ink2
            font.family: row.st.font
            font.pixelSize: 11 * row.s
            font.weight: Font.DemiBold
        }
    }

    MouseArea {
        id: hit
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.opened()
    }

    // The checkbox gets its own, larger hit area on top of the row's.
    MouseArea {
        id: boxHit
        anchors.centerIn: box
        width: 36 * row.s
        height: Math.max(36 * row.s, row.height)
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        enabled: !row.busy
        onClicked: row.toggled()
    }
}
