# Build the Linux overlay helper for agent-shell-pet (Omarchy ships all
# of this: omarchy-pkg-add base-devel qt6-base qt6-declarative).
#
#   make          build ./pet-overlay
#   make clean    remove the binary and build/
#
# After (re)building, relink the pets package and restart Emacs:
#   stow -d ~/dotfiles/stow -R pets

QMAKE ?= qmake6

all: pet-overlay

pet-overlay: main.cpp backend.cpp backend.h Main.qml resources.qrc pet-overlay.pro
	@mkdir -p build
	cd build && $(QMAKE) .. && make

clean:
	rm -rf build pet-overlay

.PHONY: all clean
