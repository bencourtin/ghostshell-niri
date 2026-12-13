import QtQuick
import QtQuick.Layouts

// Tarjeta de acceso: usuario, contraseña y sesión.
Glass {
    id: root
    radius: 28
    height: column.implicitHeight + 40
    property bool menuOpen: false

    function focusPassword() { password.forceActiveFocus(); }
    onVisibleChanged: if (visible) focusPassword()
    Component.onCompleted: focusPassword()

    // ---------- sacudida al fallar ----------
    transform: Translate { id: shakeX }
    SequentialAnimation {
        id: shake
        NumberAnimation { target: shakeX; property: "x"; to: -10; duration: 80 }
        NumberAnimation { target: shakeX; property: "x"; to: 9; duration: 80 }
        NumberAnimation { target: shakeX; property: "x"; to: -6; duration: 80 }
        NumberAnimation { target: shakeX; property: "x"; to: 4; duration: 80 }
        NumberAnimation { target: shakeX; property: "x"; to: 0; duration: 80 }
    }
    Connections {
        target: Greeter
        function onFailed() { shake.restart(); root.focusPassword(); }
        function onPhaseChanged() { if (Greeter.phase !== "auth") root.focusPassword(); }
    }

    ColumnLayout {
        id: column
        x: 20
        y: 20
        width: parent.width - 40
        spacing: 12

        // ---------- usuarios ----------
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 22
            Repeater {
                model: Greeter.users.length + 1
                delegate: Btn {
                    id: user
                    required property int index
                    readonly property bool other: index === Greeter.users.length
                    readonly property bool on: other ? Greeter.isOther : Greeter.userIndex === index
                    label: other ? "Otro" : Greeter.users[index].name
                    width: 76
                    height: 88
                    radius: 16
                    onClicked: {
                        Greeter.selectUser(index);
                        other ? otherName.forceActiveFocus() : root.focusPassword();
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 64
                        height: 64
                        radius: 32
                        color: Theme.soft
                        gradient: user.other ? null : avatar
                        border.width: 3
                        border.color: user.on ? Theme.accent : "transparent"
                        Gradient {
                            id: avatar
                            GradientStop { position: 0; color: Theme.accent }
                            GradientStop { position: 1; color: Theme.warm }
                        }
                        Text {
                            anchors.centerIn: parent
                            text: user.other ? "+" : user.label.charAt(0).toUpperCase()
                            font { family: Theme.sans; pixelSize: 24; bold: true }
                            color: user.other ? Theme.text : Theme.accentFg
                        }
                    }
                    Text {
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: user.label
                        font { family: Theme.sans; pixelSize: 13; bold: user.on }
                        color: Theme.text
                    }
                }
            }
        }

        Rectangle {
            visible: Greeter.isOther
            Layout.fillWidth: true
            implicitHeight: 48
            radius: 24
            color: Theme.field
            border.color: otherName.activeFocus ? Theme.accent : Theme.line
            border.width: otherName.activeFocus ? 2 : 1
            TextInput {
                id: otherName
                anchors.fill: parent
                anchors.leftMargin: 20
                anchors.rightMargin: 20
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                activeFocusOnTab: true
                font { family: Theme.sans; pixelSize: 15 }
                color: Theme.text
                text: Greeter.otherName
                onTextEdited: { Greeter.otherName = text; Greeter.note = ""; }
                onAccepted: root.focusPassword()
                Accessible.name: "Nombre de usuario"
                Text { visible: !parent.text; anchors.verticalCenter: parent.verticalCenter; text: "Nombre de usuario"; font: parent.font; color: Theme.muted }
            }
        }

        // ---------- contraseña ----------
        Text {
            visible: Greeter.phase === "prompt"
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: Greeter.promptText
            font { family: Theme.sans; pixelSize: 13 }
            color: Theme.text
        }
        RowLayout {
            spacing: 8
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 48
                radius: 24
                color: Theme.field
                border.width: 2
                border.color: Greeter.phase === "form" && Greeter.failures > 0 && !Greeter.secret ? Theme.danger : password.activeFocus ? Theme.accent : Theme.line
                TextInput {
                    id: password
                    property bool reveal: false
                    anchors.fill: parent
                    anchors.leftMargin: 18
                    anchors.rightMargin: 48
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    focus: true
                    activeFocusOnTab: true
                    readOnly: Greeter.phase === "auth"
                    echoMode: reveal || (Greeter.phase === "prompt" && Greeter.promptEcho) ? TextInput.Normal : TextInput.Password
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                    font { family: Theme.sans; pixelSize: 15 }
                    color: Theme.text
                    text: Greeter.secret
                    onTextEdited: { Greeter.secret = text; Greeter.note = ""; }
                    onAccepted: Greeter.submit()
                    Accessible.name: "Contraseña"
                    Text {
                        visible: !parent.text
                        anchors.verticalCenter: parent.verticalCenter
                        text: Greeter.phase === "prompt" ? "Respuesta" : "Contraseña"
                        font: parent.font
                        color: Theme.muted
                    }
                }
                Btn {
                    anchors.right: parent.right
                    anchors.rightMargin: 2
                    anchors.verticalCenter: parent.verticalCenter
                    label: "Mostrar u ocultar contraseña"
                    color: password.reveal ? Theme.soft : "transparent"
                    onClicked: password.reveal = !password.reveal
                    Icon { anchors.centerIn: parent; name: "eye" }
                }
            }
            Btn {
                label: "Entrar"
                implicitWidth: 48
                implicitHeight: 48
                color: Theme.accent
                onClicked: Greeter.submit()
                Icon { anchors.centerIn: parent; name: "enter"; color: Theme.accentFg }
            }
        }

        // ---------- sesión ----------
        Btn {
            label: "Sesión: " + (Greeter.session?.name ?? "")
            Layout.fillWidth: true
            implicitHeight: 48
            radius: 16
            color: Theme.soft
            onClicked: root.menuOpen = !root.menuOpen
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 10
                Text { text: "Sesión"; font { family: Theme.sans; pixelSize: 12 } color: Theme.muted }
                Text { Layout.fillWidth: true; text: Greeter.session?.name ?? ""; font { family: Theme.sans; pixelSize: 13; bold: true } color: Theme.text }
                Icon { name: "down"; rotation: root.menuOpen ? 180 : 0 }
            }
        }
        ColumnLayout {
            visible: root.menuOpen
            spacing: 2
            Repeater {
                model: Greeter.sessions.length
                delegate: Btn {
                    id: option
                    required property int index
                    readonly property var entry: Greeter.sessions[index]
                    label: entry?.name ?? ""
                    Layout.fillWidth: true
                    radius: 14
                    color: Greeter.sessionIndex === index ? Theme.soft : "transparent"
                    onClicked: {
                        Greeter.sessionIndex = index;
                        root.menuOpen = entry.id === "custom";
                        if (entry.id === "custom")
                            command.forceActiveFocus();
                        else
                            root.focusPassword();
                    }
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 10
                        Text { text: option.label; font { family: Theme.sans; pixelSize: 13; bold: true } color: Theme.text }
                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignRight
                            elide: Text.ElideMiddle
                            text: option.entry?.id === "custom" ? "escribir" : option.entry?.argv.join(" ") ?? ""
                            font { family: Theme.mono; pixelSize: 11 }
                            color: Theme.muted
                        }
                    }
                }
            }
            Rectangle {
                visible: Greeter.session?.id === "custom"
                Layout.fillWidth: true
                implicitHeight: 44
                radius: 14
                color: Theme.field
                border.color: command.activeFocus ? Theme.accent : Theme.line
                TextInput {
                    id: command
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    activeFocusOnTab: true
                    font { family: Theme.mono; pixelSize: 12 }
                    color: Theme.text
                    text: Greeter.customCommand
                    onTextEdited: Greeter.customCommand = text
                    onAccepted: { root.menuOpen = false; root.focusPassword(); }
                    Accessible.name: "Comando de sesión"
                    Text { visible: !parent.text; anchors.verticalCenter: parent.verticalCenter; text: "comando y argumentos"; font: parent.font; color: Theme.muted }
                }
            }
        }
    }
}
