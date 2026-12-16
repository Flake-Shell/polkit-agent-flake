// SPDX-License-Identifier: LGPL-2.1-or-later
// SPDX-FileCopyrightText: 2026 CharOfString <root@charofstring.cc>

import QtQuick

QtObject {
  required property var panelColors
  property var seedColors: ({})
  required property bool dark

  property color primary: colorFor("primary", dark ? "#cfbcff" : "#65558f")
  property color primaryText: luminance(primary) > 0.179 ? "#000000" : "#ffffff"
  property color surface: colorFor("surface_bg", dark ? "#141218" : "#fdf8ff")
  property color surfaceContainer: colorFor("surface_container", dark ? "#211f26" : "#f3edf7")
  property color surfaceContainerHigh: colorFor("surface_container_high", dark ? "#2b2930" : "#ece6f0")
  property color surfaceText: colorFor("surface_fg", dark ? "#e6e1e9" : "#1d1b20")
  property color surfaceVariantText: colorFor("surface_variant_fg", dark ? "#cac4d0" : "#49454f")
  property color secondaryContainer: colorFor("secondary_container", dark ? "#4a4458" : "#e8def8")
  property color secondaryContainerText: colorFor("secondary_container_fg", dark ? "#e8def8" : "#1d192b")
  property color outline: Qt.alpha(surfaceVariantText, 0.62)

  Behavior on primary { ColorAnimation { duration: 400; easing.type: Easing.InOutCubic } }
  Behavior on primaryText { ColorAnimation { duration: 400; easing.type: Easing.InOutCubic } }
  Behavior on surface { ColorAnimation { duration: 400; easing.type: Easing.InOutCubic } }
  Behavior on surfaceContainer { ColorAnimation { duration: 400; easing.type: Easing.InOutCubic } }
  Behavior on surfaceContainerHigh { ColorAnimation { duration: 400; easing.type: Easing.InOutCubic } }
  Behavior on surfaceText { ColorAnimation { duration: 400; easing.type: Easing.InOutCubic } }
  Behavior on surfaceVariantText { ColorAnimation { duration: 400; easing.type: Easing.InOutCubic } }
  Behavior on secondaryContainer { ColorAnimation { duration: 400; easing.type: Easing.InOutCubic } }
  Behavior on secondaryContainerText { ColorAnimation { duration: 400; easing.type: Easing.InOutCubic } }
  Behavior on outline { ColorAnimation { duration: 400; easing.type: Easing.InOutCubic } }

  function colorFor(role: string, fallback: color): color {
    return panelColors[role] ?? seedColors[role] ?? fallback
  }

  function linear(component: real): real {
    return component <= 0.04045 ? component / 12.92 : Math.pow((component + 0.055) / 1.055, 2.4)
  }

  function luminance(value: color): real {
    return 0.2126 * linear(value.r) + 0.7152 * linear(value.g) + 0.0722 * linear(value.b)
  }
}
