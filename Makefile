###############################################################
############################ Variables ########################
###############################################################

GITLAB_TOKEN="${GITLAB_API_TOKEN:=}"
GITLAB_USER="${GITLAB_API_USER:=}"
PROJECT_ROOT=$(shell pwd)
MAIN_PACKAGE_SCHEME ?= "remote-files-storage-Package"
MAIN_LIBRARY_NAME ?= "RemoteFilesStorage"
HOSTING_BASE_PATH ?= ""
GITLAB_API_TOKEN ?= ""
GITLAB_PROJECT_ID ?= "69776368"
GITLAB_API_URL ?= "https://gitlab.com"

EXECUTOR_IMAGE ?= registry.gitlab.com/intech-consulting-app/shared/executor
EXECUTOR_VERSION ?= 0.14.1

###############################################################
######################### Defaults Cmd ########################
###############################################################

.DEFAULT_GOAL= help

help: ## Quick help
	@echo ""
	@echo "Usage:"
	@echo "    make $(OBJ_COLOR)<target>$(NO_COLOR)"
	@echo ""
	@echo "Target:"
	@grep -h -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "    $(OBJ_COLOR)%-30s$(NO_COLOR) %s\n", $$1, $$2}'
	@echo ""

###############################################################
########################## Mise CLI ###########################
###############################################################

mise_install:
	mise install

mise_activate: mise_install
	mise activate -C $(ROOT_PROJECT) bash --shims

###############################################################
########################## Mint CLI ###########################
###############################################################

mint_install: mise_install
	  mise exec -- mint bootstrap

mint_bootstrap: mint_install

docker_login:
	docker login registry.gitlab.com -u $(GITLAB_USER) -p $(GITLAB_TOKEN)

###############################################################
######################### Run Linter ##########################
###############################################################

format: mint_bootstrap
	mise exec -- mint run executor format .

format_linux:
	docker run --rm --privileged --interactive --tty --volume "$(PROJECT_ROOT):/src" --workdir "/src" $(EXECUTOR_IMAGE):$(EXECUTOR_VERSION) executor format .

check_format: format
	git diff --exit-code

check_documentation: mint_bootstrap
	mise exec -- mint run executor linting documentation ./Sources\
        --reporter console

check_code: mint_bootstrap
	mise exec -- mint run executor linting code ./Sources\
        --reporter console

###############################################################
########################## Run tests ##########################
###############################################################

build: mint_bootstrap
	swift build
	swift build --show-bin-path

build_linux:
	docker run --rm --privileged --interactive --tty --volume "$(PROJECT_ROOT):/src" --workdir "/src" swift:latest swift build

###############################################################
########################## Run tests ##########################
###############################################################

test: mint_bootstrap ## Run test with fastlane
	mise exec -- mint run executor swift test  --enable-code-coverage
	mise exec -- mint run executor test report --report-for-type swift ./
	mise exec -- mint run executor coverage swift --verbose

test_linux:
	docker run --rm --privileged --interactive --tty --volume "$(PROJECT_ROOT):/src" --workdir "/src" swift:latest swift test

functional_test: ## Run functional tests against a real AWS S3 server
	@bash scripts/functional-tests.sh

###############################################################
######################## Documentation ########################
###############################################################

start_documentation_server:
	python3 -m http.server -d public

build_documentation: mint_bootstrap
	mise exec -- mint run executor xcodebuild docc\
	  --platform macOS\
		--hosting-base-path "$(HOSTING_BASE_PATH)"\
		--experimental-documentation\
		--verbose

###############################################################
###################### Run Gitlab-CLI #########################
###############################################################

labels_create: mint_bootstrap ## Create or update labels on gitlab.com
	GITLAB_CI=true mise exec -- mint run gitlab-cli labels create \
		--project-id $(GITLAB_PROJECT_ID) \
		--access-token $(GITLAB_API_TOKEN) \
		--api-url $(GITLAB_API_URL) \
		--force \
		--verbose
