COVER_PROFILE=cover.out
COVER_HTML=cover.html
APP_DIR=./bin/amm.app
APP_BIN=$(APP_DIR)/Contents/MacOS/amm
BUNDLE_ID=com.pg.amm

.PHONY: all open build build-arm64 build-amd64 build-universal clean start coverage vet lint sign

define prepare_app
	mkdir -p -v $(APP_DIR)/Contents/Resources
	mkdir -p -v $(APP_DIR)/Contents/MacOS
	cp ./appInfo/*.plist $(APP_DIR)/Contents/Info.plist
	cp ./appInfo/*.icns $(APP_DIR)/Contents/Resources/icon.icns
endef

sign:
	codesign --force --sign - --identifier $(BUNDLE_ID) --timestamp=none $(APP_BIN)
	codesign --force --deep --sign - --identifier $(BUNDLE_ID) --timestamp=none $(APP_DIR)

all: open

build: clean
	$(call prepare_app)
	go build -o $(APP_BIN) cmd/main.go
	$(MAKE) sign

build-arm64: clean
	$(call prepare_app)
	GOOS=darwin GOARCH=arm64 go build -o $(APP_BIN) cmd/main.go
	$(MAKE) sign

build-amd64: clean
	$(call prepare_app)
	GOOS=darwin GOARCH=amd64 go build -o $(APP_BIN) cmd/main.go
	$(MAKE) sign

build-universal: clean
	$(call prepare_app)
	GOOS=darwin GOARCH=arm64 go build -o ./bin/amm-arm64 cmd/main.go
	GOOS=darwin GOARCH=amd64 go build -o ./bin/amm-amd64 cmd/main.go
	lipo -create -output $(APP_BIN) ./bin/amm-arm64 ./bin/amm-amd64
	rm ./bin/amm-arm64 ./bin/amm-amd64
	$(MAKE) sign

open: build
	open ./bin

clean:
	rm -rf ./bin

start:
	go run cmd/main.go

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
