// SDDM greeter in the same style as hyprlock: clock, date and one glass card.
// Laid out for 1080p and scaled to the screen height.
import QtQuick

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: config.surface

    readonly property real s: height / 1080
    readonly property string font: "JetBrains Mono"
    readonly property string iconFont: "Material Symbols Rounded"

    property string userName: userModel.lastUser
    property int sessionIndex: sessionModel.lastIndex
    property string message: ""
    property date now: new Date()

    function alpha(c, a) {
        const q = Qt.color(c)
        return Qt.rgba(q.r, q.g, q.b, a)
    }

    function login() {
        if (password.text === "") return
        message = ""
        sddm.login(userName, password.text, sessionIndex)
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.message = "Wrong password"
            password.text = ""
        }
    }

    // First login ever: there is no "last user" yet
    Repeater {
        model: userModel
        Item {
            Component.onCompleted: if (root.userName === "") root.userName = model.name
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    // Already blurred and darkened by sddm-sync.sh
    Image {
        anchors.fill: parent
        source: config.background ? "file://" + config.background : ""
        fillMode: Image.PreserveAspectCrop
    }

    component Label: Text {
        color: config.text
        font.family: root.font
        font.bold: true
        textFormat: Text.PlainText
    }

    // Icon + text button for the bottom row
    component Chip: Rectangle {
        id: chip
        property string icon
        property string label: ""
        signal clicked()

        implicitWidth: row.implicitWidth + 24 * root.s
        implicitHeight: 40 * root.s
        radius: 10 * root.s
        color: area.containsMouse ? root.alpha(config.primary, 0.20) : "transparent"

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 8 * root.s
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.icon
                color: config.textDim
                font.family: root.iconFont
                font.bold: false
                font.pixelSize: 20 * root.s
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: chip.label !== ""
                text: chip.label
                color: config.textDim
                font.pixelSize: 14 * root.s
            }
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -190 * root.s
        text: Qt.formatTime(root.now, "HH:mm")
        font.weight: Font.ExtraBold
        font.pixelSize: 146 * root.s
    }

    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -85 * root.s
        text: root.now.toLocaleDateString(Qt.locale("en_US"), "dddd, MMMM d")
        color: config.textDim
        font.pixelSize: 24 * root.s
    }

    Rectangle {
        id: card
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 80 * root.s
        width: 400 * root.s
        height: 170 * root.s
        radius: 14 * root.s
        color: root.alpha(config.surface, 0.72)
        border.width: 1
        border.color: root.alpha(config.primary, 0.30)

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 28 * root.s
            spacing: 10 * root.s
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: "account_circle"
                font.family: root.iconFont
                font.bold: false
                font.pixelSize: 24 * root.s
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: root.userName
                font.pixelSize: 20 * root.s
            }
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 86 * root.s
            width: 340 * root.s
            height: 48 * root.s
            radius: 10 * root.s
            color: root.alpha(config.surfaceHighest, 0.45)
            border.width: 1
            border.color: root.message !== "" ? config.error : root.alpha(config.primary, 0.30)

            TextInput {
                id: password
                anchors.fill: parent
                anchors.margins: 12 * root.s
                focus: true
                clip: true
                echoMode: TextInput.Password
                // No caret: it would cross the placeholder; the dots show the input
                cursorDelegate: Item {}
                passwordCharacter: "●"
                horizontalAlignment: TextInput.AlignHCenter
                verticalAlignment: TextInput.AlignVCenter
                color: config.text
                selectionColor: root.alpha(config.primary, 0.40)
                font.family: root.font
                font.pixelSize: 14 * root.s
                font.letterSpacing: 3 * root.s
                onTextEdited: root.message = ""
                onAccepted: root.login()
            }

            Label {
                anchors.centerIn: parent
                visible: password.text === ""
                text: root.message !== "" ? root.message
                    : keyboard.capsLock ? "Caps Lock is on" : "Password"
                color: root.message !== "" ? config.error : config.textDim
                font.bold: false
                font.pixelSize: 14 * root.s
            }
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 32 * root.s
        spacing: 8 * root.s

        // Click to switch between sessions
        Chip {
            id: session
            property var names: []
            icon: "desktop_windows"
            label: names[root.sessionIndex] || ""
            onClicked: root.sessionIndex = (root.sessionIndex + 1) % sessionModel.rowCount()

            Repeater {
                model: sessionModel
                Item {
                    Component.onCompleted: {
                        const list = session.names.slice()
                        list[index] = model.name
                        session.names = list
                    }
                }
            }
        }
        Chip {
            visible: keyboard.layouts.length > 1
            icon: "keyboard"
            label: visible ? keyboard.layouts[keyboard.currentLayout].shortName.toUpperCase() : ""
            onClicked: keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length
        }
        Chip { icon: "bedtime"; onClicked: sddm.suspend() }
        Chip { icon: "restart_alt"; onClicked: sddm.reboot() }
        Chip { icon: "power_settings_new"; onClicked: sddm.powerOff() }
    }
}
