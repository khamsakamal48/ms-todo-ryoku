pragma ComponentBehavior: Bound

import QtQuick

// One task in full, opened by clicking its row: the notes, the steps (tick
// them here), links (meeting notes, the email), and the due day and reminder,
// which change in Microsoft To Do as soon as you pick them. Microsoft's web app
// can't open a single task from a link, so this is where a task is read.
Item {
    id: d

    property var st
    property var service
    property real s: 1
    property real maxHeight: 420 * s
    signal closed()

    readonly property var task: service ? service.detail : null
    readonly property bool editing: timeField.activeFocus
    property bool picking: false     // custom reminder time row
    property string pickDay: "today"

    function ymd(x) { return Qt.formatDate(x, "yyyy-MM-dd"); }
    function plusDays(n) { const x = new Date(); x.setHours(0, 0, 0, 0); x.setDate(x.getDate() + n); return x; }
    function laterToday() { const x = new Date(); x.setMinutes(0, 0, 0); x.setHours(x.getHours() + 3); return x; }
    readonly property bool laterFits: laterToday().getDate() === new Date().getDate()
    readonly property bool eveningFits: new Date().getHours() < 17

    function dueLabel(v) {
        if (!v) return "No due date";
        const a = new Date(v + "T00:00:00");
        const n = Math.round((a - plusDays(0)) / 86400000);
        const day = n === 0 ? "today" : n === 1 ? "tomorrow" : n === -1 ? "yesterday" : Qt.formatDate(a, "ddd d MMM");
        return "Due " + day;
    }
    function remindLabel(v) {
        if (!v) return "No reminder";
        const a = new Date(v);
        const day = new Date(a); day.setHours(0, 0, 0, 0);
        const n = Math.round((day - plusDays(0)) / 86400000);
        const when = n === 0 ? "today" : n === 1 ? "tomorrow" : Qt.formatDate(a, "ddd d MMM");
        return "Reminder " + when + " " + Qt.formatTime(a, "HH:mm");
    }
    function setDue(v) { service.updateDetail(["--due", v || "none"]); }
    function setRemind(v) { picking = false; service.updateDetail(["--remind", v || "none"]); }
    function applyPicked() {
        const t = timeField.text.trim();
        if (!/^([01]?\d|2[0-3]):[0-5]\d$/.test(t)) { err.text = "Time must look like 14:30"; return; }
        const at = (pickDay === "tomorrow" ? ymd(plusDays(1)) : ymd(plusDays(0))) + "T" + (t.length === 4 ? "0" + t : t);
        if (new Date(at) < new Date()) { err.text = "That time has already passed"; return; }
        err.text = "";
        setRemind(at);
    }

    implicitHeight: Math.min(body.implicitHeight, maxHeight)

    Flickable {
        anchors.fill: parent
        contentHeight: body.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height

        Column {
            id: body
            width: parent.width
            spacing: 14 * d.s

            // back + list + star
            Item {
                width: parent.width
                height: 28 * d.s
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4 * d.s
                    Icon { anchors.verticalCenter: parent.verticalCenter; text: "chevron_left"; size: 20 * d.s; color: d.st.accentText }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Back"
                        color: d.st.accentText
                        font.family: d.st.font
                        font.pixelSize: 13 * d.s
                        font.weight: Font.Medium
                    }
                }
                MouseArea {
                    width: 70 * d.s; height: parent.height
                    cursorShape: Qt.PointingHandCursor
                    onClicked: d.closed()
                }
                Item {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 28 * d.s; height: width
                    readonly property bool high: !!d.task && d.task.importance === "high"
                    Icon {
                        anchors.centerIn: parent
                        text: "star"
                        filled: parent.high
                        size: 19 * d.s
                        color: parent.high ? d.st.dangerText : d.st.ink3
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: d.service.updateDetail(["--importance", parent.high ? "normal" : "high"])
                    }
                }
            }

            // title
            Text {
                width: parent.width
                text: d.task ? d.task.title : ""
                color: d.st.ink
                font.family: d.st.display
                font.pixelSize: 16 * d.s
                font.weight: Font.DemiBold
                wrapMode: Text.Wrap
            }

            // notes
            Text {
                width: parent.width
                visible: text.length > 0
                text: d.task && d.task.notes ? d.task.notes : ""
                color: d.st.ink2
                font.family: d.st.font
                font.pixelSize: 12.5 * d.s
                lineHeight: 1.15
                wrapMode: Text.Wrap
            }
            Text {
                visible: !!d.service && d.service.detailLoading
                text: "Loading details…"
                color: d.st.ink3
                font.family: d.st.font
                font.pixelSize: 12 * d.s
            }

            // links
            Flow {
                width: parent.width
                spacing: 6 * d.s
                visible: !!d.task && !!d.task.links && d.task.links.length > 0
                Repeater {
                    model: d.task && d.task.links ? d.task.links : []
                    delegate: Chip {
                        required property var modelData
                        st: d.st; s: d.s
                        icon: "open_in_new"
                        label: modelData.label
                        onClicked: d.service.openUrl(modelData.url)
                    }
                }
            }

            // steps
            Column {
                width: parent.width
                spacing: 2 * d.s
                visible: !!d.task && !!d.task.steps && d.task.steps.length > 0
                Text {
                    text: "Steps · " + (d.task && d.task.steps ? d.task.steps.filter(x => x.done).length + " of " + d.task.steps.length : "")
                    color: d.st.ink2
                    font.family: d.st.font
                    font.pixelSize: 11.5 * d.s
                    font.weight: Font.DemiBold
                    bottomPadding: 4 * d.s
                }
                Repeater {
                    model: d.task && d.task.steps ? d.task.steps : []
                    delegate: Item {
                        id: stepRow
                        required property var modelData
                        width: parent.width
                        height: Math.max(20 * d.s, stepText.implicitHeight) + 10 * d.s
                        Rectangle {
                            anchors.fill: parent
                            anchors.leftMargin: -6 * d.s
                            anchors.rightMargin: -6 * d.s
                            radius: d.st.rowRadius * d.s
                            color: stepHit.containsMouse ? d.st.fill : "transparent"
                        }
                        Rectangle {
                            id: stepBox
                            anchors.verticalCenter: parent.verticalCenter
                            width: 17 * d.s; height: width
                            radius: width / 2
                            color: stepRow.modelData.done ? d.st.accent : "transparent"
                            border.width: stepRow.modelData.done ? 0 : Math.max(1.5, 1.6 * d.s)
                            border.color: stepHit.containsMouse ? d.st.accent : d.st.ring
                            Icon {
                                anchors.centerIn: parent
                                visible: stepRow.modelData.done
                                text: "check"
                                size: 13 * d.s
                                color: d.st.accentInk
                            }
                        }
                        Text {
                            id: stepText
                            anchors.left: stepBox.right
                            anchors.leftMargin: 10 * d.s
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: stepRow.modelData.name
                            color: stepRow.modelData.done ? d.st.ink3 : d.st.ink
                            font.family: d.st.font
                            font.pixelSize: 12.5 * d.s
                            font.strikeout: stepRow.modelData.done
                            wrapMode: Text.Wrap
                        }
                        MouseArea {
                            id: stepHit
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: d.service.toggleStep(stepRow.modelData.id)
                        }
                    }
                }
            }

            Rectangle { width: parent.width; height: 1; color: d.st.hairline }

            // due
            Column {
                width: parent.width
                spacing: 6 * d.s
                Text {
                    text: d.dueLabel(d.task ? d.task.due : "")
                    color: d.st.ink2; font.family: d.st.font; font.pixelSize: 11.5 * d.s; font.weight: Font.DemiBold
                }
                Flow {
                    width: parent.width
                    spacing: 6 * d.s
                    Chip { st: d.st; s: d.s; label: "None"; selected: !!d.task && !d.task.due; onClicked: d.setDue("") }
                    Chip { st: d.st; s: d.s; label: "Today"; icon: "today"
                           selected: !!d.task && d.task.due === d.ymd(d.plusDays(0)); onClicked: d.setDue(d.ymd(d.plusDays(0))) }
                    Chip { st: d.st; s: d.s; label: "Tomorrow"
                           selected: !!d.task && d.task.due === d.ymd(d.plusDays(1)); onClicked: d.setDue(d.ymd(d.plusDays(1))) }
                    Chip { st: d.st; s: d.s; label: "Next week"
                           selected: !!d.task && d.task.due === d.ymd(d.plusDays(7)); onClicked: d.setDue(d.ymd(d.plusDays(7))) }
                }
            }

            // reminder
            Column {
                width: parent.width
                spacing: 6 * d.s
                Text {
                    text: d.remindLabel(d.task ? d.task.reminder : "")
                    color: d.st.ink2; font.family: d.st.font; font.pixelSize: 11.5 * d.s; font.weight: Font.DemiBold
                }
                Flow {
                    width: parent.width
                    spacing: 6 * d.s
                    Chip { st: d.st; s: d.s; label: "None"; selected: !!d.task && !d.task.reminder && !d.picking; onClicked: d.setRemind("") }
                    Chip {
                        st: d.st; s: d.s; visible: d.laterFits; icon: "schedule"
                        label: "Later · " + Qt.formatTime(d.laterToday(), "HH:mm")
                        onClicked: d.setRemind(Qt.formatDateTime(d.laterToday(), "yyyy-MM-ddTHH:mm"))
                    }
                    Chip { st: d.st; s: d.s; visible: d.eveningFits; label: "This evening"
                           onClicked: d.setRemind(d.ymd(d.plusDays(0)) + "T18:00") }
                    Chip { st: d.st; s: d.s; label: "Tomorrow 9:00"
                           onClicked: d.setRemind(d.ymd(d.plusDays(1)) + "T09:00") }
                    Chip {
                        st: d.st; s: d.s; label: "Pick…"; icon: "edit_calendar"; selected: d.picking
                        onClicked: { d.picking = true; timeField.forceActiveFocus(); timeField.selectAll(); }
                    }
                }
                Row {
                    visible: d.picking
                    spacing: 6 * d.s
                    Chip { st: d.st; s: d.s; label: "Today"; selected: d.pickDay === "today"; onClicked: d.pickDay = "today" }
                    Chip { st: d.st; s: d.s; label: "Tomorrow"; selected: d.pickDay === "tomorrow"; onClicked: d.pickDay = "tomorrow" }
                    Item {
                        width: 70 * d.s; height: 28 * d.s
                        Rectangle {
                            anchors.fill: parent
                            radius: height / 2
                            color: d.st.dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(1, 1, 1, 0.65)
                            border.width: 1
                            border.color: timeField.activeFocus ? d.st.soft(d.st.accent, 0.6) : d.st.hairline
                        }
                        Icon { x: 8 * d.s; anchors.verticalCenter: parent.verticalCenter; text: "alarm"; size: 13 * d.s; color: d.st.ink3 }
                        TextInput {
                            id: timeField
                            anchors.right: parent.right
                            anchors.rightMargin: 10 * d.s
                            anchors.verticalCenter: parent.verticalCenter
                            text: "09:00"
                            maximumLength: 5
                            color: d.st.ink
                            selectionColor: d.st.accent
                            selectedTextColor: d.st.accentInk
                            font.family: d.st.font
                            font.pixelSize: 12.5 * d.s
                            font.weight: Font.DemiBold
                            Keys.onReturnPressed: d.applyPicked()
                            Keys.onEnterPressed: d.applyPicked()
                            Keys.onEscapePressed: d.picking = false
                        }
                    }
                    Pill { st: d.st; s: d.s; primary: true; label: "Set"; onClicked: d.applyPicked() }
                }
                Text {
                    id: err
                    visible: text.length > 0
                    color: d.st.dangerText
                    font.family: d.st.font
                    font.pixelSize: 12 * d.s
                }
            }

            // actions
            Row {
                anchors.right: parent.right
                spacing: 8 * d.s
                Pill {
                    st: d.st; s: d.s; label: "To Do"; icon: "open_in_new"
                    onClicked: d.service.openUrl(d.task && d.task.webUrl ? d.task.webUrl : "https://to-do.office.com/tasks/")
                }
                Pill {
                    st: d.st; s: d.s; primary: true
                    label: d.task && d.task.done ? "Reopen" : "Complete"; icon: "check"
                    onClicked: { d.service.toggle(d.task.listId, d.task.id); d.closed(); }
                }
            }
        }
    }
}
