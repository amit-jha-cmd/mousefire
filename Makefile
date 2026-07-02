APP_NAME          := MouseFire
# Bundle identifier — keep in sync with Resources/Info.plist (CFBundleIdentifier).
# Used by `reset-tcc` to clear this app's Accessibility grant.
BUNDLE_ID         ?= app.mousefire.MouseFire
CONFIG            ?= debug
APP_DIR           := build/$(APP_NAME).app
CONTENTS          := $(APP_DIR)/Contents
DIST              := dist

INFO_PLIST        ?= Resources/Info.plist
ENTITLEMENTS      ?= Resources/MouseFire.entitlements
ICON              ?= Resources/MouseFire.icns

# Code-signing identity. Defaults to ad-hoc ("-") so anyone can build with no
# Apple account — the app still runs locally once you grant Accessibility.
# Override for distribution (a Developer ID identity is required to notarize):
#   make app CODESIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)"
# Using a stable identity keeps the Accessibility grant from resetting each rebuild.
CODESIGN_IDENTITY ?= -

# Developer ID identity used by the `release` target (signed + notarizable build).
# Override to match your certificate: `make release DEVID="Developer ID Application: … (TEAMID)"`.
DEVID             ?= Developer ID Application

# Notarization credentials for `notarize` / `release`. Store them once with:
#   xcrun notarytool store-credentials MouseFire \
#       --apple-id you@example.com --team-id TEAMID --password <app-specific-password>
# then run `make release NOTARY_PROFILE=MouseFire`. CI instead sets the API-key trio
# (NOTARY_KEY / NOTARY_KEY_ID / NOTARY_ISSUER); either path works.
NOTARY_PROFILE    ?=
NOTARY_KEY        ?=
NOTARY_KEY_ID     ?=
NOTARY_ISSUER     ?=

# Optional version stamping — the release pipeline passes these from the git tag.
# When empty, the values already in Info.plist are used unchanged.
MARKETING_VERSION ?=
BUILD_NUMBER      ?=

# Version used to name distribution artifacts (dist/MouseFire-<version>.dmg).
VERSION           := $(if $(MARKETING_VERSION),$(MARKETING_VERSION),$(shell /usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$(INFO_PLIST)"))
DMG               := $(DIST)/$(APP_NAME)-$(VERSION).dmg

.PHONY: all build test app run sign dmg notarize release icon clean reset-tcc identities help

all: app

## build: compile the package
build:
	swift build -c $(CONFIG)

## test: run the MouseFireKit unit tests
test:
	swift test

## icon: regenerate Resources/MouseFire.icns from Scripts/generate_icon.swift
icon:
	Scripts/make-icon.sh

## app: assemble and codesign build/MouseFire.app (Hardened Runtime, sandbox off)
app: build
	@echo "Assembling $(APP_DIR)…"
	@rm -rf "$(APP_DIR)"
	@mkdir -p "$(CONTENTS)/MacOS" "$(CONTENTS)/Resources"
	@BIN="$$(swift build -c $(CONFIG) --show-bin-path)/$(APP_NAME)"; \
		cp "$$BIN" "$(CONTENTS)/MacOS/$(APP_NAME)"
	@cp "$(INFO_PLIST)" "$(CONTENTS)/Info.plist"
	@if [ -n "$(MARKETING_VERSION)" ]; then \
		/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $(MARKETING_VERSION)" "$(CONTENTS)/Info.plist"; \
	fi
	@if [ -n "$(BUILD_NUMBER)" ]; then \
		/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $(BUILD_NUMBER)" "$(CONTENTS)/Info.plist"; \
	fi
	@if [ -f "$(ICON)" ]; then \
		cp "$(ICON)" "$(CONTENTS)/Resources/MouseFire.icns"; \
		/usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string MouseFire" "$(CONTENTS)/Info.plist" 2>/dev/null || true; \
	fi
	@codesign --force --options runtime --timestamp \
		--sign "$(CODESIGN_IDENTITY)" \
		--entitlements "$(ENTITLEMENTS)" \
		"$(APP_DIR)"
	@echo "Signed $(APP_DIR) with identity: $(CODESIGN_IDENTITY)"

## run: (re)launch the signed app
run: app
	@pkill -x $(APP_NAME) >/dev/null 2>&1 || true
	open "$(APP_DIR)"

## dmg: build a release app and package dist/MouseFire-<version>.dmg (drag-to-install)
dmg:
	@$(MAKE) app CONFIG=release CODESIGN_IDENTITY="$(CODESIGN_IDENTITY)"
	@mkdir -p "$(DIST)"
	@Scripts/make-dmg.sh "$(APP_DIR)" "$(DMG)" "$(APP_NAME)"
	@if [ "$(CODESIGN_IDENTITY)" != "-" ]; then \
		echo "Signing $(DMG)…"; \
		codesign --force --timestamp --sign "$(CODESIGN_IDENTITY)" "$(DMG)"; \
	fi

## notarize: submit dist/MouseFire-<version>.dmg to Apple and staple the ticket
notarize:
	@[ -f "$(DMG)" ] || { echo "error: $(DMG) not found — run 'make dmg' first" >&2; exit 1; }
	@echo "Submitting $(DMG) to the notary service (this can take a few minutes)…"
	@if [ -n "$(NOTARY_PROFILE)" ]; then \
		xcrun notarytool submit "$(DMG)" --keychain-profile "$(NOTARY_PROFILE)" --wait; \
	elif [ -n "$(NOTARY_KEY)" ] && [ -n "$(NOTARY_KEY_ID)" ] && [ -n "$(NOTARY_ISSUER)" ]; then \
		xcrun notarytool submit "$(DMG)" --key "$(NOTARY_KEY)" --key-id "$(NOTARY_KEY_ID)" --issuer "$(NOTARY_ISSUER)" --wait; \
	else \
		echo "error: set NOTARY_PROFILE, or NOTARY_KEY + NOTARY_KEY_ID + NOTARY_ISSUER" >&2; exit 1; \
	fi
	@echo "Stapling ticket…"
	@xcrun stapler staple "$(DMG)"
	@echo "Notarized and stapled: $(DMG)"

## release: full distribution build — Developer ID signed, DMG, notarized, stapled
release:
	@echo "Building release with identity: $(DEVID)"
	@$(MAKE) dmg CODESIGN_IDENTITY="$(DEVID)"
	@$(MAKE) notarize
	@shasum -a 256 "$(DMG)" | tee "$(DMG).sha256"
	@echo "Release artifact ready: $(DMG)"

## reset-tcc: forget the Accessibility grant (for clean permission testing)
reset-tcc:
	tccutil reset Accessibility $(BUNDLE_ID)

## identities: list available code-signing identities
identities:
	security find-identity -v -p codesigning

## clean: remove build artifacts
clean:
	rm -rf .build build $(DIST)

## help: list the documented targets
help:
	@grep -E '^## ' $(MAKEFILE_LIST) | sed 's/^## /  /'
