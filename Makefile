APP_NAME  := GhistxUI
APP_BUNDLE := $(APP_NAME).app
BINARY     := .build/release/$(APP_NAME)
ICONSET    := .build/AppIcon.iconset
ICNS       := .build/AppIcon.icns

.PHONY: app icon install clean

## Build a release .app bundle in the current directory
app: $(BINARY) $(ICNS)
	@rm -rf $(APP_BUNDLE)
	@mkdir -p $(APP_BUNDLE)/Contents/MacOS
	@mkdir -p $(APP_BUNDLE)/Contents/Resources
	@cp $(BINARY) $(APP_BUNDLE)/Contents/MacOS/$(APP_NAME)
	@cp Resources/Info.plist $(APP_BUNDLE)/Contents/Info.plist
	@cp $(ICNS) $(APP_BUNDLE)/Contents/Resources/AppIcon.icns
	@codesign --sign - --force --deep $(APP_BUNDLE)
	@echo "Built $(APP_BUNDLE)"

$(BINARY):
	swift build -c release 2>&1

## Render AppIcon.svg → .iconset → .icns
$(ICNS): Resources/AppIcon.svg Scripts/make_icon.swift
	@mkdir -p .build
	@swift Scripts/make_icon.swift Resources/AppIcon.svg $(ICONSET)
	@iconutil -c icns $(ICONSET) -o $(ICNS)
	@echo "Built $(ICNS)"

icon: $(ICNS)

## Install to /Applications
install: app
	@cp -r $(APP_BUNDLE) /Applications/$(APP_BUNDLE)
	@echo "Installed to /Applications/$(APP_BUNDLE)"

clean:
	@rm -rf $(APP_BUNDLE) .build
