// SPDX-License-Identifier: LGPL-2.1-or-later
// Identity and password field styling adapted & re-licensed from Husky Panel's NetworkWirelessPage.qml.
// SPDX-FileCopyrightText: 2026 CharOfString <root@charofstring.cc>

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts
import QtQuick.Templates as T
import LXQt.Policykit

Basic.ApplicationWindow {
    id: window

    required property PolicykitAgentGUI controller

    title: controller.finalNotice ? controller.noticeTitle
                                  : qsTranslate("PolicykitAgentGUI", "Authentication Required")
    flags: Qt.Dialog | Qt.WindowStaysOnTopHint
    width: Math.min(440, Screen.desktopAvailableWidth)
    height: Math.min(content.implicitHeight + 48, Screen.desktopAvailableHeight * 0.85)
    color: md3.surface
    palette.windowText: md3.surfaceText
    palette.text: md3.surfaceText
    palette.highlight: md3.primary
    palette.highlightedText: md3.primaryText
    LayoutMirroring.enabled: controller.layoutDirection === Qt.RightToLeft
    LayoutMirroring.childrenInherit: true

    SystemPalette { id: systemPalette }

    Md3Palette {
        id: md3
        panelColors: window.controller.panelColors
        dark: md3.luminance(systemPalette.window) < md3.luminance(systemPalette.windowText)
    }

    component BodyText: Text {
        color: md3.surfaceVariantText
        font.pixelSize: 14
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        lineHeight: 1.25
    }

    component Heading: BodyText {
        color: md3.surfaceText
        font.pixelSize: 24
        font.weight: Font.Medium
        Accessible.role: Accessible.Heading
    }

    component FieldLabel: BodyText {
        property bool highlighted: false

        color: highlighted ? md3.primary : md3.surfaceVariantText
        font.pixelSize: 12
        font.weight: Font.Medium
        Behavior on color { ColorAnimation { duration: 150; easing.type: Easing.OutCubic } }
    }

    component FieldBackground: Rectangle {
        id: fieldBackground

        required property bool highlighted
        property bool hovered: false

        radius: 8
        color: hovered ? md3.surfaceContainerHigh : md3.surfaceContainer
        border.color: md3.outline
        Behavior on color { ColorAnimation { duration: 150; easing.type: Easing.OutCubic } }

        Rectangle {
            anchors.fill: fieldBackground
            radius: fieldBackground.radius
            color: "transparent"
            border.width: 2
            border.color: md3.primary
            opacity: fieldBackground.highlighted ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        }
    }

    component PopupMotion: Transition {
        id: motion

        required property bool opening

        ParallelAnimation {
            NumberAnimation {
                property: "opacity"
                to: motion.opening ? 1 : 0
                duration: motion.opening ? 180 : 120
                easing.type: motion.opening ? Easing.OutCubic : Easing.InCubic
            }

            NumberAnimation {
                property: "scale"
                to: motion.opening ? 1 : 0.96
                duration: motion.opening ? 180 : 120
                easing.type: motion.opening ? Easing.OutCubic : Easing.InCubic
            }
        }
    }

    function submit() {
        if (!controller.awaitingResponse || busyDialog.visible)
            return

        const response = responseField.text
        responseField.clear()
        controller.submit(response)
    }

    onClosing: function(close) {
        close.accepted = false
        controller.dismiss()
    }

    onVisibleChanged: {
        if (visible) {
            reveal.restart()
            if (controller.awaitingResponse)
                responseField.forceActiveFocus()
        } else {
            reveal.stop()
            responseField.clear()
            busyDialog.close()
        }
    }

    ParallelAnimation {
        id: reveal

        NumberAnimation {
            target: content
            property: "opacity"
            from: 0
            to: 1
            duration: 180
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: revealOffset
            property: "y"
            from: 8
            to: 0
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    Shortcut {
        sequences: [StandardKey.Cancel]
        enabled: window.active && !busyDialog.visible && !identityBox.popup.visible
        onActivated: window.controller.dismiss()
    }

    Connections {
        target: window.controller

        function onPromptChanged() {
            responseField.clear()
            if (window.controller.awaitingResponse && !busyDialog.visible)
                responseField.forceActiveFocus()
        }

        function onNoticeChanged() {
            if (window.controller.finalNotice && !busyDialog.visible)
                buttons.standardButton(T.DialogButtonBox.Ok).forceActiveFocus()
        }

        function onAuthenticationBusy(title, text) {
            busyDialog.title = title
            busyText.text = text
            busyDialog.open()
        }
    }

    ColumnLayout {
        id: content
        anchors.fill: parent
        anchors.margins: 24
        spacing: 20
        transform: Translate { id: revealOffset }

        Basic.ScrollView {
            id: scrollView
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: form.implicitHeight
            contentWidth: availableWidth
            contentHeight: form.implicitHeight
            clip: true
            Basic.ScrollBar.horizontal.policy: T.ScrollBar.AlwaysOff
            Basic.ScrollBar.vertical: Basic.ScrollBar {
                width: 6
                padding: 1
                contentItem: Rectangle {
                    radius: 2
                    color: md3.outline
                }
            }

            ColumnLayout {
                id: form
                width: scrollView.availableWidth
                spacing: 16

                BodyText {
                    Layout.fillWidth: true
                    visible: !window.controller.finalNotice && text.length > 0
                    text: window.controller.message
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: !window.controller.finalNotice
                    spacing: 4

                    FieldLabel {
                        id: identityLabel
                        text: qsTranslate("PolicykitAgentGUI", "Identity:")
                        highlighted: identityBox.activeFocus || identityBox.down || identityMenu.expanded
                    }

                    Basic.ComboBox {
                        id: identityBox
                        Layout.fillWidth: true
                        implicitHeight: 48
                        model: window.controller.identities
                        currentIndex: window.controller.identityIndex
                        leftPadding: mirrored ? 44 : 14
                        rightPadding: mirrored ? 14 : 44
                        font.pixelSize: 14
                        hoverEnabled: true
                        Accessible.name: identityLabel.text
                        onActivated: index => window.controller.chooseIdentity(index)

                        background: FieldBackground {
                            highlighted: identityLabel.highlighted
                            hovered: identityBox.hovered
                        }

                        contentItem: Text {
                            text: identityBox.displayText
                            textFormat: Text.PlainText
                            font: identityBox.font
                            color: md3.surfaceText
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                        }

                        indicator: Item {
                            x: identityBox.mirrored ? 14 : identityBox.width - width - 14
                            y: (identityBox.height - height) / 2
                            width: 16
                            height: 16
                            rotation: identityMenu.expanded ? 180 : 0
                            Behavior on rotation { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                            Rectangle {
                                x: 3; y: 7; width: 7; height: 2
                                radius: 1
                                rotation: 45
                                color: md3.surfaceVariantText
                            }

                            Rectangle {
                                x: 7; y: 7; width: 7; height: 2
                                radius: 1
                                rotation: -45
                                color: md3.surfaceVariantText
                            }
                        }

                        delegate: Basic.ItemDelegate {
                            id: identityOption
                            required property int index
                            required property string modelData
                            readonly property bool selected: index === identityBox.currentIndex
                            width: identityList.width
                            implicitHeight: 44
                            leftPadding: 12
                            rightPadding: 12
                            highlighted: identityBox.highlightedIndex === index
                            hoverEnabled: true

                            background: Rectangle {
                                radius: 6
                                color: identityOption.selected ? md3.secondaryContainer
                                       : (identityOption.highlighted || identityOption.hovered
                                           ? Qt.alpha(md3.surfaceText, 0.08) : "transparent")
                            }

                            contentItem: Text {
                                text: identityOption.modelData
                                textFormat: Text.PlainText
                                color: identityOption.selected ? md3.secondaryContainerText : md3.surfaceText
                                font.pixelSize: 14
                                verticalAlignment: Text.AlignVCenter
                                elide: Text.ElideRight
                            }
                        }

                        popup: Basic.Popup {
                            id: identityMenu

                            property bool expanded: false

                            y: identityBox.height + 4
                            width: identityBox.width
                            padding: 6
                            topMargin: 6
                            bottomMargin: 6
                            implicitHeight: contentItem.implicitHeight + topPadding + bottomPadding
                            height: Math.min(implicitHeight, window.height - topMargin - bottomMargin)
                            opacity: 0
                            scale: 0.96
                            transformOrigin: T.Popup.Top
                            enter: PopupMotion { opening: true }
                            exit: PopupMotion { opening: false }
                            onAboutToShow: expanded = true
                            onAboutToHide: expanded = false

                            background: Rectangle {
                                radius: 12
                                color: md3.surfaceContainerHigh
                                border.color: md3.outline
                            }

                            contentItem: ListView {
                                id: identityList
                                clip: true
                                spacing: 2
                                implicitHeight: Math.min(contentHeight, 220)
                                model: identityBox.delegateModel
                                currentIndex: identityBox.highlightedIndex
                                boundsBehavior: Flickable.StopAtBounds
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: notice.implicitHeight + 24
                    visible: window.controller.noticeTitle.length > 0
                    radius: 12
                    color: md3.surfaceContainer

                    ColumnLayout {
                        id: notice
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 4

                        BodyText {
                            Layout.fillWidth: true
                            visible: !window.controller.finalNotice
                            text: window.controller.noticeTitle
                            color: md3.surfaceText
                            font.weight: Font.Medium
                        }

                        BodyText {
                            Layout.fillWidth: true
                            text: window.controller.noticeText
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: window.controller.awaitingResponse
                    spacing: 4

                    FieldLabel {
                        id: promptLabel
                        Layout.fillWidth: true
                        text: window.controller.prompt
                        highlighted: responseField.activeFocus
                    }

                    Basic.TextField {
                        id: responseField
                        Layout.fillWidth: true
                        implicitHeight: 48
                        leftPadding: 14
                        rightPadding: 14
                        font.pixelSize: 14
                        color: md3.surfaceText
                        selectionColor: md3.primary
                        selectedTextColor: md3.primaryText
                        Accessible.name: promptLabel.text
                        echoMode: window.controller.echo ? TextInput.Normal : TextInput.Password
                        passwordMaskDelay: 0
                        inputMethodHints: window.controller.echo ? Qt.ImhNone
                                          : Qt.ImhHiddenText | Qt.ImhSensitiveData
                                            | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                        onAccepted: window.submit()

                        background: FieldBackground {
                            highlighted: responseField.activeFocus
                        }
                    }
                }
            }
        }

        Basic.DialogButtonBox {
            id: buttons
            Layout.fillWidth: true
            spacing: 8
            padding: 0
            implicitHeight: 44
            background: null
            alignment: Qt.AlignRight
            buttonLayout: T.DialogButtonBox.GnomeLayout
            standardButtons: window.controller.finalNotice ? T.DialogButtonBox.Ok
                                                            : T.DialogButtonBox.Ok | T.DialogButtonBox.Cancel
            delegate: Md3Button {
                colors: md3
                filled: T.DialogButtonBox.buttonRole === T.DialogButtonBox.AcceptRole
            }
            onAccepted: window.controller.finalNotice ? window.controller.dismiss() : window.submit()
            onRejected: window.controller.dismiss()
        }
    }

    Binding {
        target: buttons.standardButton(T.DialogButtonBox.Ok)
        property: "enabled"
        value: window.controller.awaitingResponse || window.controller.finalNotice
    }

    Basic.Dialog {
        id: busyDialog
        anchors.centerIn: parent
        width: Math.min(360, window.width - 32)
        padding: 24
        modal: true
        focus: true
        closePolicy: T.Popup.CloseOnEscape
        standardButtons: T.Dialog.Ok
        opacity: 0
        scale: 0.96
        enter: PopupMotion { opening: true }
        exit: PopupMotion { opening: false }
        Basic.Overlay.modal: Rectangle { color: Qt.rgba(0, 0, 0, 0.32) }

        background: Rectangle {
            radius: 24
            color: md3.surfaceContainerHigh
        }

        header: Heading {
            text: busyDialog.title
            topPadding: 24
            leftPadding: 24
            rightPadding: 24
        }

        footer: Basic.DialogButtonBox {
            padding: 24
            topPadding: 0
            implicitHeight: 44 + bottomPadding
            background: null
            alignment: Qt.AlignRight
            delegate: Md3Button { colors: md3; filled: true }
        }

        onClosed: {
            if (window.controller.awaitingResponse)
                responseField.forceActiveFocus()
            else if (window.controller.finalNotice)
                buttons.standardButton(T.DialogButtonBox.Ok).forceActiveFocus()
        }

        contentItem: BodyText {
            id: busyText
        }
    }
}
