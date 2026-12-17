// The overlay window: transparent, borderless, always on top.
// main.cpp attaches LayerShellQt before the window is first shown,
// turning it into a wlr-layer-shell surface Hyprland composites
// unmanaged; the frameless flags are the fallback when the platform is
// X11 rather than Wayland.
//
// Layout mirrors the macOS helper: sprite at the right edge,
// notification cards stacked down the left with their tops tucked under
// the pet.  All numbers come from the backend.

import QtQuick
import QtQuick.Window

Window {
    id: root

    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"
    visible: backend.windowVisible

    width: backend.windowWidth
    height: backend.windowHeight
    // Ignored by layer-shell (which anchors instead), but steers output
    // selection on multi-monitor setups and positions the X11 fallback.
    x: backend.windowX
    y: backend.windowY

    // The sprite: one pre-extracted PNG per animation frame, swapped by
    // source.  Nearest-neighbour scaling, like the macOS helper.
    Image {
        id: sprite
        x: root.width - width - backend.spriteInset
        y: 0
        width: backend.spriteWidth
        height: backend.spriteHeight
        fillMode: Image.PreserveAspectFit
        smooth: false
        cache: true
        source: backend.source
    }

    Repeater {
        model: backend.cardsVisible ? backend.cards : []

        delegate: Rectangle {
            x: backend.cardLeft
            y: backend.cardTop + index * (height + 8) // kCardGap
            width: 276 // kCardWidth
            height: 72 // kCardHeight
            radius: 17
            color: backend.lightTheme ? "#f7f5ecf7" : "#0e0e0ef5"
            border.width: 1
            border.color: backend.lightTheme ? "#55d1c7b2" : "#33ffffff"

            Text {
                x: 14
                y: 12
                width: parent.width - 58 // leave room for the status dot
                text: modelData.title
                color: backend.lightTheme ? "#1f1f1f" : "#ffffff"
                font.pixelSize: 13
                font.bold: true
                elide: Text.ElideRight
            }

            Text {
                x: 14
                y: 34
                width: parent.width - 28
                text: modelData.body
                color: backend.lightTheme ? "#333333f0" : "#ffffffdb"
                font.pixelSize: 12
                elide: Text.ElideRight
                maximumLineCount: 2
                wrapMode: Text.WordWrap
            }

            // Status dot: green when the turn is done, red on error,
            // neutral while the agent works.
            Rectangle {
                x: parent.width - 28
                y: 15
                width: 14
                height: 14
                radius: 7
                color: modelData.status === "done" ? "#1fc261"
                     : modelData.status === "error" ? "#e4574c"
                     : backend.lightTheme ? "#a0a0a0" : "#c8c8c8"
            }
        }
    }
}
