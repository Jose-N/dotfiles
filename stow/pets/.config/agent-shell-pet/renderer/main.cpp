// pet-overlay: the GNU/Linux counterpart of agent-shell-pet's macOS
// native renderer.  Emacs (the agent-shell-pet package) owns agent state,
// animation timing, and frame extraction; this helper just draws the PNG
// frames it is told to draw, in a transparent always-on-top
// wlr-layer-shell surface, so Hyprland composites the pet instead of
// Emacs repainting a child frame.
//
// It speaks the exact NDJSON protocol of renderers/macos on stdin:
// show / frame / collapse / clear / hide / quit.

#include "backend.h"

#include <LayerShellQt/Window>

#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickWindow>

#include <QGuiApplication>

namespace
{
// Map the package's corner names onto layer-shell anchors, and place the
// margins on the anchored edges so the pet's corner stays pinned while
// notification cards grow the window inward.
void applyLayerPlacement(LayerShellQt::Window *shell, const PetBackend &backend)
{
    using Anchor = LayerShellQt::Window::Anchor;
    const QString position = backend.positionString();
    Anchor horizontal = Anchor::AnchorLeft;
    Anchor vertical = Anchor::AnchorTop;
    QMargins margins(backend.marginX(), backend.marginY(), 0, 0);
    if (position == QLatin1String("bottom-right")) {
        horizontal = Anchor::AnchorRight;
        vertical = Anchor::AnchorBottom;
        margins = QMargins(0, 0, backend.marginX(), backend.marginY());
    } else if (position == QLatin1String("top-right")) {
        horizontal = Anchor::AnchorRight;
        margins = QMargins(0, backend.marginY(), backend.marginX(), 0);
    } else if (position == QLatin1String("bottom-left")) {
        vertical = Anchor::AnchorBottom;
        margins = QMargins(backend.marginX(), 0, 0, backend.marginY());
    }
    shell->setAnchors(LayerShellQt::Window::Anchors(horizontal | vertical));
    shell->setMargins(margins);
}
} // namespace

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("pet-overlay"));
    // Give the compositor an app id, so Hyprland layer rules can match
    // the pet surface if the user wants one.
    app.setDesktopFileName(QStringLiteral("pet-overlay"));
    // The window follows the protocol, not the window manager: closing it
    // must not end the session Emacs still drives.
    app.setQuitOnLastWindowClosed(false);

    PetBackend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("backend"), &backend);
    engine.load(QUrl(QStringLiteral("qrc:/Main.qml")));
    if (engine.rootObjects().isEmpty())
        return 1;

    // Attach the layer-shell integration to the QML window before its
    // platform surface exists (the window only becomes visible once
    // Emacs sends `show'): that turns it into a zwlr_layer_surface
    // instead of an xdg-toplevel Hyprland would manage and decorate.
    for (QObject *object : engine.rootObjects()) {
        auto *window = qobject_cast<QQuickWindow *>(object);
        if (!window)
            continue;
        LayerShellQt::Window *shell = LayerShellQt::Window::get(window);
        shell->setScope(QStringLiteral("pet-overlay")); // Hyprland namespace
        shell->setLayer(LayerShellQt::Window::LayerOverlay);
        // The pet floats: no focus stealing, no reserved screen space.
        shell->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityNone);
        shell->setExclusiveZone(-1);
        shell->setScreen(QGuiApplication::primaryScreen());
        // Layer placement follows the same geometry updates that resize
        // the window, so re-apply it whenever they change.
        QObject::connect(&backend, &PetBackend::geometryChanged, window,
                         [shell, &backend] { applyLayerPlacement(shell, backend); });
        applyLayerPlacement(shell, backend);
    }

    backend.start();
    return app.exec();
}
