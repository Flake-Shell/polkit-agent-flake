// SPDX-License-Identifier: LGPL-2.1-or-later
// Identity and password field styling adapted & re-licensed from Husky Panel's NetActionButton.qml.
// SPDX-FileCopyrightText: 2026 CharOfString <root@charofstring.cc>

import QtQuick
import QtQuick.Templates as T
import LXQt.Policykit

T.Button {
    id: button

    required property Md3Palette colors
    property bool filled: false
    readonly property color ink: !enabled ? Qt.alpha(colors.surfaceText, 0.38)
                                        : (filled ? colors.primaryText : colors.primary)

    implicitWidth: Math.max(80, implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: 44
    leftPadding: 18
    rightPadding: 18
    hoverEnabled: true
    font.pixelSize: 14
    font.weight: Font.Medium

    onPressed: {
        ripple.originX = pressX
        ripple.originY = pressY
        rippleAnimation.restart()
    }

    contentItem: Text {
        text: button.text
        textFormat: Text.PlainText
        font: button.font
        color: button.ink
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    background: Rectangle {
        id: face
        radius: 8
        color: button.filled ? (button.enabled ? button.colors.primary
                                               : Qt.alpha(button.colors.surfaceText, 0.12))
                             : "transparent"
        border.width: button.filled ? 0 : 1
        border.color: button.ink

        Rectangle {
            anchors.fill: face
            radius: face.radius
            color: Qt.alpha(button.ink, button.down || button.visualFocus ? 0.10 : (button.hovered ? 0.08 : 0))
            Behavior on color { ColorAnimation { duration: 120 } }
        }

        Canvas {
            id: ripple
            anchors.fill: face
            property real originX
            property real originY
            property real radius
            opacity: 0

            onRadiusChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                const r = face.radius
                ctx.clearRect(0, 0, width, height)
                ctx.save()
                ctx.beginPath()
                ctx.moveTo(r, 0)
                ctx.arcTo(width, 0, width, height, r)
                ctx.arcTo(width, height, 0, height, r)
                ctx.arcTo(0, height, 0, 0, r)
                ctx.arcTo(0, 0, width, 0, r)
                ctx.closePath()
                ctx.clip()
                ctx.beginPath()
                ctx.arc(originX, originY, radius, 0, 2 * Math.PI)
                ctx.fillStyle = button.ink
                ctx.fill()
                ctx.restore()
            }

            ParallelAnimation {
                id: rippleAnimation
                NumberAnimation {
                    target: ripple
                    property: "radius"
                    from: 0
                    to: Math.hypot(ripple.width, ripple.height)
                    duration: 400
                    easing.type: Easing.OutCubic
                }
                SequentialAnimation {
                    PropertyAction { target: ripple; property: "opacity"; value: 0.16 }
                    PauseAnimation { duration: 120 }
                    NumberAnimation { target: ripple; property: "opacity"; to: 0; duration: 280 }
                }
            }
        }

        Rectangle {
            anchors.fill: face
            radius: face.radius
            color: "transparent"
            border.width: 2
            border.color: button.ink
            opacity: button.visualFocus ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        }
    }
}
