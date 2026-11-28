###############################################################
############################ Variables ########################
###############################################################

PROJECT_ROOT=$(shell pwd)
HOSTING_BASE_PATH ?= ""

###############################################################
######################### Defaults Cmd ########################
###############################################################

.DEFAULT_GOAL= help

help: ## Quick help
	@echo ""
	@echo "Usage:"
	@echo "    make <target>"
	@echo ""
	@echo "Target:"
	@grep -h -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "    %-30s %s\n", $$1, $$2}'
	@echo ""

###############################################################
########################## Mise CLI ###########################
###############################################################

mise_install: ## Install the tools pinned in mise.toml
	mise install

###############################################################
######################### Run Linter ##########################
###############################################################

format: mise_install ## Format the code
	mise run format

check_format: format ## Format then fail if anything changed
	git diff --exit-code

check_documentation: mise_install ## Lint code documentation
	mise run check_documentation

check_code: mise_install ## Lint source code
	mise run check_code

lint: mise_install ## Run all static checks
	mise run lint

###############################################################
############################ Build ############################
###############################################################

build: ## Build the package
	swift build
	swift build --show-bin-path

build_platforms: mise_install ## Build the libraries for every supported Apple platform
	mise run build-platforms

build_linux: ## Build the package in a Linux Docker container
	docker run --rm --privileged --interactive --tty --volume "$(PROJECT_ROOT):/src" --workdir "/src" swift:latest swift build

###############################################################
########################## Run tests ##########################
###############################################################

test: mise_install ## Run the package tests
	mise run test

test_coverage: mise_install ## Run the tests with a coverage report
	mise run test-coverage

test_ios: mise_install ## Run the tests on an iPhone simulator
	mise run test-ios

test_linux: ## Run the tests in a Linux Docker container
	docker run --rm --privileged --interactive --tty --volume "$(PROJECT_ROOT):/src" --workdir "/src" swift:latest swift test

functional_test: ## Run functional tests against a real AWS S3 server
	@bash scripts/functional-tests.sh

###############################################################
######################## Documentation ########################
###############################################################

build_documentation: mise_install ## Build the DocC documentation into ./public
	mise run build_documentations macOS --hosting-base-path "$(HOSTING_BASE_PATH)"

start_documentation_server: ## Serve ./public locally
	python3 -m http.server -d public
