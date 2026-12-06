.PHONY: gen gen-l10n gen-drift gen-web clean clean-gen analyze test format run-web build-apk build-appbundle build-ios build-web build-linux build-macos build-windows

DRIFT_TAG := drift-2.35.4
DRIFT_RELEASE := https://github.com/simolus3/drift/releases/download/$(DRIFT_TAG)
DRIFT_PKG := $(HOME)/.pub-cache/hosted/pub.dev/$(DRIFT_TAG)

gen: gen-l10n gen-drift gen-web

gen-l10n:
	flutter gen-l10n

gen-drift:
	flutter pub run build_runner build --delete-conflicting-outputs

gen-web:
	curl -fsSL -o web/drift_worker.js "$(DRIFT_RELEASE)/drift_worker.js"
	curl -fsSL -o web/sqlite3.wasm "$(DRIFT_RELEASE)/sqlite3.wasm" || cp "$(DRIFT_PKG)/extension/devtools/build/sqlite3.wasm" web/sqlite3.wasm

clean-gen:
	find lib -name '*.g.dart' -delete

clean:
	flutter clean

analyze:
	flutter analyze

test:
	flutter test

format:
	dart format .

run-web:
	flutter run -d chrome \
		--web-header=Cross-Origin-Opener-Policy=same-origin \
		--web-header=Cross-Origin-Embedder-Policy=require-corp

build-apk:
	flutter build apk --release

build-appbundle:
	flutter build appbundle --release

build-ios:
	flutter build ios --release --no-codesign

build-web: gen-web
	flutter build web --release

build-linux:
	flutter build linux --release

build-macos:
	flutter build macos --release

build-windows:
	flutter build windows --release

