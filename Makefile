NAME       = snake-tournament
SERVICE    = snake-tournament
DEPLOY_DIR ?= /opt/challenge
TARGET     = $(DEPLOY_DIR)/$(NAME)
SUDO      := $(shell [ -w $(TARGET) ] || echo sudo)
APP_BIN    = bin/$(NAME)

.PHONY: all build deploy clean lint swagger serve migrate migrate.up migrate.down mockery

all: build deploy

lint:
	golangci-lint run --fix

# -trimpath и сборка пакета (а не файла main.go): бинарник не зависит от путей
# на машине сборщика и содержит коммит (go version -m bin/snake-tournament)
build:
	CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -trimpath -o $(APP_BIN) ./cmd/app

deploy:
	@test -x $(APP_BIN) || { echo "нет $(APP_BIN), сначала выполните make build"; exit 1; }
	cd $(DEPLOY_DIR) && docker compose stop $(SERVICE)
	$(SUDO) install -D -m 755 $(APP_BIN) $(TARGET)/$(NAME)
	cd $(DEPLOY_DIR) && docker compose up -d $(SERVICE)

clean:
	rm -rf bin

swagger:
	swag init --parseDependency --parseInternal -g ./cmd/app/main.go --exclude go -o ./docs

serve:
	go run ./cmd/app

migrate:
	$(APP_BIN) migrate -version $(version)

migrate.down:
	$(APP_BIN) migrate -seq down

migrate.up:
	$(APP_BIN) migrate -seq up

mockery:
	go tool mockery
