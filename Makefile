# Builds a single-file Linux executable (AppImage).
# Requires: flutter, libgtk-3-dev. Downloads appimagetool if not on PATH.

APP       := game_4096
BUNDLE    := build/linux/x64/release/bundle
APPDIR    := build/linux/AppDir
APPIMAGE  := dist/4096-x86_64.AppImage
TOOL_URL  := https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage
APPIMAGETOOL ?= $(or $(shell command -v appimagetool 2>/dev/null),build/linux/appimagetool)

.PHONY: all linux appimage clean

all: appimage

linux:
	flutter build linux --release

appimage: $(APPIMAGE)

$(APPIMAGE): linux $(APPIMAGETOOL)
	rm -rf $(APPDIR)
	mkdir -p $(APPDIR)
	cp -r $(BUNDLE)/. $(APPDIR)/
	cp assets/icon/icon.png $(APPDIR)/$(APP).png
	printf '%s\n' \
	  '[Desktop Entry]' \
	  'Type=Application' \
	  'Name=4096' \
	  'Comment=A 4096 puzzle game' \
	  'Exec=$(APP)' \
	  'Icon=$(APP)' \
	  'Categories=Game;' \
	  'Terminal=false' > $(APPDIR)/$(APP).desktop
	printf '%s\n' \
	  '#!/bin/sh' \
	  'HERE="$$(dirname "$$(readlink -f "$$0")")"' \
	  'exec "$$HERE/$(APP)" "$$@"' > $(APPDIR)/AppRun
	chmod +x $(APPDIR)/AppRun
	chmod -R a+rX $(APPDIR)
	mkdir -p dist
	ARCH=x86_64 $(APPIMAGETOOL) --no-appstream $(APPDIR) $@
	@echo "Built: $@"

build/linux/appimagetool:
	mkdir -p $(dir $@)
	curl -sSL -o $@ $(TOOL_URL)
	chmod +x $@

clean:
	rm -rf build/linux dist
