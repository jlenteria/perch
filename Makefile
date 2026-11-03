FLUTTER ?= flutter
UNIT ?=
DEVICE ?=
APP ?= perch
# The name a release artefact carries, as opposed to the bundle's folder name.
APP_NAME ?= Perch
BUNDLE_ID ?= com.bling.perch
PYTHON ?= python3
STAGED ?= build/macos/Build/Products/Release/$(APP).app
# Read from pubspec.yaml, so the file name is the version the app reports.
APP_VERSION = $(shell $(PYTHON) -c 'from pathlib import Path; print(next(line.split(":", 1)[1].strip() for line in Path("pubspec.yaml").read_text().splitlines() if line.startswith("version:")))')
APK-STAGED ?= build/app/outputs/flutter-apk/app-release.apk
APK ?= build/app/outputs/flutter-apk/$(APP_NAME)-$(APP_VERSION).apk
APP_ID ?= $(BUNDLE_ID)
# The Android command line tools rarely end up on PATH.
ADB ?= $(shell command -v adb 2>/dev/null || echo "$(HOME)/Library/Android/sdk/platform-tools/adb")
DEVICE_FLAG := $(if $(DEVICE),-d $(DEVICE),)
ADB_DEVICE := $(if $(DEVICE),-s $(DEVICE),)

# Only dispatch to a platform this machine can actually build for. Same rule as
# toolshed: a broken compile is a failure, not "not available".
IS_MAC := $(filter Darwin,$(shell uname -s))
RUN_TARGET := $(strip $(if $(IS_MAC),run-macos,))

.PHONY: help setup upgrade run run-macos run-all build build-macos install install-macos install-android install-ios build-android build-ios test analyze format format-check icons check clean doctor

help:
	@echo "setup         flutter pub get"
	@echo "upgrade       flutter pub upgrade --major-versions"
	@echo "run           flutter run (add DEVICE=<id> to target a device)"
	@echo "run-macos     flutter run -d macos"
	@echo "run-all       flutter run on this machine's desktop platform"
	@echo "build         flutter build macos --release"
	@echo "install-macos build, then replace and relaunch /Applications/$(APP).app"
	@echo "install       build + install for whatever is attached (phone, else this desktop)"
	@echo "install-android build release APK, adb install -r and start it (DEVICE=<serial>)"
	@echo "install-ios   build release iOS app and install it on the device/simulator"
	@echo "build-android flutter build apk --release, copied to $(APP_NAME)-<version>.apk"
	@echo "build-ios     flutter build ios --release"
	@echo "test          flutter test (add UNIT=<path> for one file)"
	@echo "analyze       flutter analyze"
	@echo "format        dart format lib test"
	@echo "format-check  dart format --output=none --set-exit-if-changed lib test"
	@echo "icons         regenerate the launcher and splash artwork (needs Pillow)"
	@echo "check         analyze + format-check + test"
	@echo "clean         remove build artifacts and .dart_tool"
	@echo "doctor        flutter doctor"

setup:
	$(FLUTTER) pub get

upgrade:
	$(FLUTTER) pub upgrade --major-versions

run:
	$(FLUTTER) run $(if $(DEVICE),-d $(DEVICE),)

run-macos:
	$(FLUTTER) run -d macos

run-all:
ifeq ($(RUN_TARGET),)
	@echo "No Flutter desktop target for $(shell uname -s)." && exit 1
else
	@$(MAKE) $(RUN_TARGET)
endif

build: build-macos

build-macos:
	$(FLUTTER) build macos --release

# `make build` only leaves the bundle under build/; this puts it where it
# belongs and relaunches it, and keeps the bundle it replaced as a timestamped
# copy in /tmp instead of deleting it.
install-macos: build-macos
	@test -d $(STAGED) || { echo "no bundle at $(STAGED)"; exit 1; }
	-pkill -f "/Applications/$(APP).app/Contents/MacOS/$(APP)"
	@for i in 1 2 3 4 5 6 7 8 9 10; do \
		pgrep -f "/Applications/$(APP).app/Contents/MacOS/$(APP)" >/dev/null \
			|| break; sleep 0.5; done
	@if [ -d /Applications/$(APP).app ]; then \
		kept=/tmp/$(APP).app.$$(date +%Y%m%dT%H%M%S); \
		mv /Applications/$(APP).app $$kept; \
		echo "the bundle it replaced is at $$kept"; fi
	cp -R $(STAGED) /Applications/$(APP).app
	@open -g /Applications/$(APP).app
	@echo "installed /Applications/$(APP).app"

# A phone is the usual reason to ask for "install", so it wins over the desktop
# build whenever one is attached.
install:
	@if $(ADB) devices 2>/dev/null | grep -qE '[[:space:]]device$$'; then \
		$(MAKE) install-android; \
	elif [ -n "$(IS_MAC)" ]; then \
		$(MAKE) install-macos; \
	else \
		echo "No Android device attached, and this is not a Mac."; exit 1; \
	fi

# adb rather than `flutter install` so the app is also started afterwards.
install-android: build-android
	@test -x $(ADB) \
		|| { echo "adb not found at $(ADB) - pass ADB=<path>"; exit 1; }
	$(ADB) $(ADB_DEVICE) install -r $(APK)
	@$(ADB) $(ADB_DEVICE) shell monkey -p $(APP_ID) \
		-c android.intent.category.LAUNCHER 1 >/dev/null
	@echo "installed $(APP_ID) on $(if $(DEVICE),$(DEVICE),the attached device)"

install-ios: build-ios
	$(FLUTTER) install $(DEVICE_FLAG)
	@echo "installed $(APP) on $(if $(DEVICE),$(DEVICE),the attached device)"

# Flutter calls its output app-release.apk, which names neither the app nor the
# build, so the release is copied to a file that does.
build-android:
	$(FLUTTER) build apk --release
	cp $(APK-STAGED) $(APK)
	@echo "release APK: $(APK)"

build-ios:
	$(FLUTTER) build ios --release

test:
	$(FLUTTER) test $(UNIT)

analyze:
	$(FLUTTER) analyze

format:
	dart format lib test

format-check:
	dart format --output=none --set-exit-if-changed lib test

# The launcher and splash artwork is generated rather than hand-drawn, so the
# geometry lives in the script and every PNG is reproducible.
icons:
	python3 scripts/generate_icons.py

check: analyze format-check test

clean:
	$(FLUTTER) clean
	rm -rf .dart_tool build

doctor:
	$(FLUTTER) doctor
