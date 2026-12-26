import QtQuick

Item {
    id: root

    required property var controller
    property bool showPresentation: true
    property int maximumLength: 32767
    property alias displayName: view.displayName
    property alias aside: view.aside
    readonly property Item background: view.background
    readonly property rect doorway: view.doorway
    property alias hour24: view.hour24
    property alias multipleUsers: view.multipleUsers

    signal userStepRequested(int direction)
    function placeOf(key) { return view.placeOf(key); }

    PasswordInput {
        id: input
        inputContext: root.controller
        controller: root.controller.controller
        inputBlocked: !root.controller.acceptingInput
        maximumLength: root.maximumLength
        onSubmitRequested: root.controller.submit()
    }
    Layout {
        id: view
        anchors.fill: parent
        visible: root.showPresentation
        controller: root.controller.controller
        inputTarget: input
        revealText: showPassword ? input.text : ""
        interactive: root.controller.acceptingInput
        powerInteractive: root.controller.active
        onTyped: text => { if (input.enabled) root.controller.currentText += text; }
        onEraseRequested: if (input.enabled) root.controller.currentText = root.controller.currentText.slice(0, -1)
        onSubmitRequested: root.controller.submit()
        onShutdownRequested: root.controller.requestPower("shutdown")
        onRestartRequested: root.controller.requestPower("restart")
        onUserStepRequested: direction => root.userStepRequested(direction)
    }
    MouseArea {
        anchors.fill: parent
        enabled: !root.showPresentation
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        onEntered: input.forceActiveFocus()
    }
    Connections {
        target: root.controller
        function onInputReset() { view.showPassword = false; }
        function onRefocusRequested() {
            if (input.enabled)
                input.forceActiveFocus();
        }
    }
}
