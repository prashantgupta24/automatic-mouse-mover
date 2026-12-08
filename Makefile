# Builds a Universal (arm64 + x86_64) macOS app bundle: bin/amm.app
#
#   make            build, sign and open the bin folder
#   make build      build and sign bin/amm.app
#   make verify     show the architectures and signature of the app
#   make zip        build and package bin/amm.zip for distribution
#
# Override the signing identity for distribution, e.g.
#   make build SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" SIGN_FLAGS="--options runtime --timestamp"

APP_NAME        := amm
BIN_DIR         := ./bin
APP             := $(BIN_DIR)/$(APP_NAME).app
APP_BINARY      := $(APP)/Contents/MacOS/$(APP_NAME)
BUILD_DIR       := $(BIN_DIR)/build
MAIN            := ./cmd/main.go

# "-" means ad-hoc signing: enough to run locally on Apple Silicon.
SIGN_IDENTITY   ?= -
# Extra codesign flags, e.g. "--options runtime --timestamp" for notarization.
SIGN_FLAGS      ?=

# Minimum macOS version. Current Go toolchains emit objects for macOS 13 (Ventura),
# so anything lower only produces "built for newer macOS" linker warnings.
# Setting this explicitly also matters for the cgo code in robotgo/screenshot:
# without it clang targets the SDK's macOS version, and APIs that are obsoleted
# there (e.g. CGDisplayCreateImageForRect on macOS 15+) fail to compile.
MACOSX_DEPLOYMENT_TARGET ?= 13.0
export MACOSX_DEPLOYMENT_TARGET
GO_LDFLAGS      ?= -s -w

COVER_PROFILE=cover.out
COVER_HTML=cover.html

.PHONY: all build open clean start test coverage vet lint verify zip \
	build-arm64 build-amd64 universal bundle sign check-macos \
	$(COVER_PROFILE) $(COVER_HTML)

all: open

check-macos:
	@if [ "$$(uname -s)" != "Darwin" ]; then \
		echo "The Universal app can only be built on macOS (needs Xcode command line tools: lipo, codesign)."; \
		exit 1; \
	fi

build: clean check-macos universal bundle sign verify

build-arm64:
	mkdir -p $(BUILD_DIR)
	CGO_ENABLED=1 GOOS=darwin GOARCH=arm64 CC="clang -arch arm64" \
		go build -trimpath -ldflags "$(GO_LDFLAGS)" -o $(BUILD_DIR)/$(APP_NAME)-arm64 $(MAIN)

build-amd64:
	mkdir -p $(BUILD_DIR)
	CGO_ENABLED=1 GOOS=darwin GOARCH=amd64 CC="clang -arch x86_64" \
		go build -trimpath -ldflags "$(GO_LDFLAGS)" -o $(BUILD_DIR)/$(APP_NAME)-amd64 $(MAIN)

universal: build-arm64 build-amd64
	lipo -create -output $(BUILD_DIR)/$(APP_NAME) \
		$(BUILD_DIR)/$(APP_NAME)-arm64 $(BUILD_DIR)/$(APP_NAME)-amd64

bundle:
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	cp ./appInfo/Info.plist $(APP)/Contents/Info.plist
	cp ./appInfo/icon.icns $(APP)/Contents/Resources/icon.icns
	cp $(BUILD_DIR)/$(APP_NAME) $(APP_BINARY)
	chmod +x $(APP_BINARY)

sign:
	codesign --force --deep --sign "$(SIGN_IDENTITY)" $(SIGN_FLAGS) $(APP)
	codesign --verify --strict --verbose=2 $(APP)

verify:
	lipo -info $(APP_BINARY)
	@archs="$$(lipo -archs $(APP_BINARY))"; \
	for arch in arm64 x86_64; do \
		case " $$archs " in *" $$arch "*) ;; *) echo "ERROR: $$arch slice missing (found: $$archs)"; exit 1;; esac; \
	done; \
	echo "OK: Universal binary (arm64 + x86_64)"
	file $(APP_BINARY)
	@codesign --display --verbose=2 $(APP) 2>&1 | grep -E "Identifier|Signature|Authority|Format" || true

zip: build
	cd $(BIN_DIR) && ditto -c -k --keepParent $(APP_NAME).app $(APP_NAME).zip
	@echo "Created $(BIN_DIR)/$(APP_NAME).zip"

open: build
	open $(BIN_DIR)

clean:
	rm -rf ./bin

start:
	go run $(MAIN)

test: coverage

coverage: $(COVER_HTML)

$(COVER_HTML): $(COVER_PROFILE)
	go tool cover -html=$(COVER_PROFILE) -o $(COVER_HTML)

$(COVER_PROFILE):
	go test -v -failfast -race -coverprofile=$(COVER_PROFILE) ./...

vet:
	go vet ./...

lint:
	go list ./... | grep -v vendor | grep -v /assets/ | xargs -L1 golint -set_exit_status
