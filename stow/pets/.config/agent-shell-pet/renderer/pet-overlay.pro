QT += quick
CONFIG += c++17
TEMPLATE = app
TARGET = pet-overlay

# The wlr-layer-shell attachment (Hyprland understands it).
LIBS += -lLayerShellQtInterface

SOURCES += main.cpp backend.cpp
HEADERS += backend.h
RESOURCES += resources.qrc

# Keep the stowed tree clean: the binary lands beside the sources (that
# is what stow links into ~/.config), all build chatter goes to build/.
DESTDIR = $$PWD
MOC_DIR = $$PWD/build/moc
OBJECTS_DIR = $$PWD/build/obj
RCC_DIR = $$PWD/build/rcc
