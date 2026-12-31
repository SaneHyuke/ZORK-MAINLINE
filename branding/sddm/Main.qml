import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: root
    color: "#0b1220"
    Image {
        anchors.fill: parent
        source: "zork-wallpaper.png"
        fillMode: Image.PreserveAspectCrop
    }
    Rectangle {
        anchors.centerIn: parent
        width: Math.min(390, root.width - 32)
        height: form.implicitHeight + 48
        radius: 12
        color: "#ed111c2e"
        border.color: "#2b746d"
        ColumnLayout {
            id: form
            anchors.fill: parent
            anchors.margins: 24
            spacing: 12
            Label { text: "ZORK-MAINLINE"; color: "#2ee6a8"; font.pixelSize: 24; font.bold: true }
            TextField {
                id: username
                Layout.fillWidth: true
                placeholderText: "Usuário"
                text: userModel.lastUser
                focus: true
            }
            TextField {
                id: password
                Layout.fillWidth: true
                placeholderText: "Senha"
                echoMode: TextInput.Password
                onAccepted: sddm.login(username.text, password.text, session.currentIndex)
            }
            ComboBox {
                id: session
                Layout.fillWidth: true
                model: sessionModel
                textRole: "name"
                Component.onCompleted: currentIndex = sessionModel.lastIndex
            }
            Button {
                Layout.fillWidth: true
                text: "Entrar"
                onClicked: sddm.login(username.text, password.text, session.currentIndex)
            }
            Label { id: error; color: "#ff9999"; visible: text.length > 0 }
        }
    }
    Connections {
        target: sddm
        function onLoginFailed() { error.text = "Falha ao entrar."; password.clear() }
    }
}
