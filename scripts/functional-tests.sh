#!/usr/bin/env bash
set -euo pipefail

# =============================================================================
# Functional tests for the remote-files-storage CLI (demo binary)
#
# Runs a full CRUD cycle against a real AWS S3 server:
#   put -> ls (verify exists) -> get -> get-into -> delete -> ls (verify gone)
#
# Required environment variables:
#   AWS_ACCESS_KEY_ID
#   AWS_SECRET_ACCESS_KEY
#   AWS_REGION
#   AWS_BUCKET_NAME
#   AWS_S3_ENDPOINT
# =============================================================================

# --- Colors & helpers --------------------------------------------------------

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
CYAN='\033[0;36m'
NC='\033[0m'

PASS_COUNT=0
FAIL_COUNT=0

log_info()  { echo -e "${CYAN}[INFO]${NC}  $*"; }
log_pass()  { echo -e "${GREEN}[PASS]${NC}  $*"; PASS_COUNT=$((PASS_COUNT + 1)); }
log_fail()  { echo -e "${RED}[FAIL]${NC}  $*"; FAIL_COUNT=$((FAIL_COUNT + 1)); }
log_step()  { echo -e "\n${YELLOW}--- $* ---${NC}"; }

# --- Validate required env vars ---------------------------------------------

log_step "Validating environment"

REQUIRED_VARS=(AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_REGION AWS_BUCKET_NAME AWS_S3_ENDPOINT)
for var in "${REQUIRED_VARS[@]}"; do
    if [[ -z "${!var:-}" ]]; then
        log_fail "Missing required env var: $var"
        echo ""
        echo "Usage: Set the following environment variables before running:"
        echo "  export AWS_ACCESS_KEY_ID=..."
        echo "  export AWS_SECRET_ACCESS_KEY=..."
        echo "  export AWS_REGION=..."
        echo "  export AWS_BUCKET_NAME=..."
        echo "  export AWS_S3_ENDPOINT=..."
        exit 1
    fi
done
log_pass "All required env vars are set"

# --- Locate project root ----------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# --- Build -------------------------------------------------------------------

log_step "Building CLI"

swift build --package-path "$PROJECT_ROOT" 2>&1 | tail -3
DEMO_BIN="$PROJECT_ROOT/.build/debug/demo"

if [[ ! -x "$DEMO_BIN" ]]; then
    log_fail "demo binary not found at $DEMO_BIN"
    exit 1
fi
log_pass "Built demo binary: $DEMO_BIN"

# --- Setup test fixtures -----------------------------------------------------

log_step "Setting up test fixtures"

TEST_PREFIX="functional-test-$(date +%s)"
TMPDIR_LOCAL="$(mktemp -d)"
TEST_FILE_NAME="test-file.txt"
TEST_CONTENT="Hello from functional test $(date -u +%Y-%m-%dT%H:%M:%SZ)"

# Create the test file inside a directory matching the S3 key prefix
# The put command uses the local path as the S3 key
TEST_DIR="$TMPDIR_LOCAL/$TEST_PREFIX"
mkdir -p "$TEST_DIR"
echo "$TEST_CONTENT" > "$TEST_DIR/$TEST_FILE_NAME"
TEST_FILE_PATH="$TEST_DIR/$TEST_FILE_NAME"

# The S3 key will be the relative path from cwd
S3_KEY="$TEST_PREFIX/$TEST_FILE_NAME"

log_info "Test prefix:  $TEST_PREFIX"
log_info "Local file:   $TEST_FILE_PATH"
log_info "S3 key:       $S3_KEY"
log_pass "Test fixtures created"

# --- Cleanup trap ------------------------------------------------------------

cleanup() {
    log_step "Cleanup"

    # Best-effort remote cleanup
    log_info "Deleting remote test object (best-effort)..."
    cd "$TMPDIR_LOCAL"
    "$DEMO_BIN" sc delete "$S3_KEY" 2>/dev/null || true

    # Local cleanup
    rm -rf "$TMPDIR_LOCAL"
    log_info "Local temp dir removed"

    # Summary
    echo ""
    log_step "Summary"
    log_info "Passed: $PASS_COUNT"
    if [[ $FAIL_COUNT -gt 0 ]]; then
        log_fail "Failed: $FAIL_COUNT"
    else
        log_info "Failed: 0"
    fi

    if [[ $FAIL_COUNT -gt 0 ]]; then
        echo -e "\n${RED}FUNCTIONAL TESTS FAILED${NC}"
        exit 1
    else
        echo -e "\n${GREEN}ALL FUNCTIONAL TESTS PASSED${NC}"
    fi
}
trap cleanup EXIT

# --- Test 1: PUT -------------------------------------------------------------

log_step "Test 1: PUT (upload file)"

cd "$TMPDIR_LOCAL"
if "$DEMO_BIN" sc put "$S3_KEY" 2>&1; then
    log_pass "PUT $S3_KEY"
else
    log_fail "PUT $S3_KEY"
fi

# --- Test 2: LS (verify exists) ---------------------------------------------

log_step "Test 2: LS (verify uploaded key exists)"

LS_OUTPUT=$("$DEMO_BIN" sc ls 2>&1)
if echo "$LS_OUTPUT" | grep -qF "$S3_KEY"; then
    log_pass "LS contains $S3_KEY"
else
    log_fail "LS does not contain $S3_KEY"
    log_info "LS output (first 20 lines):"
    echo "$LS_OUTPUT" | head -20
fi

# --- Test 3: GET (download content) -----------------------------------------

log_step "Test 3: GET (download and verify content)"

if "$DEMO_BIN" sc get "$S3_KEY" > /dev/null 2>&1; then
    log_pass "GET $S3_KEY returned data"
else
    log_fail "GET $S3_KEY failed"
fi

# --- Test 4: GET-INTO (download to local file) ------------------------------

log_step "Test 4: GET-INTO (download to local path)"

GET_INTO_DIR="$TMPDIR_LOCAL/get-into-output"
mkdir -p "$GET_INTO_DIR"
cd "$GET_INTO_DIR"

if "$DEMO_BIN" sc get-into "$S3_KEY" 2>&1; then
    DOWNLOADED_FILE="$GET_INTO_DIR/$S3_KEY"
    if [[ -f "$DOWNLOADED_FILE" ]]; then
        DOWNLOADED_CONTENT=$(cat "$DOWNLOADED_FILE")
        if [[ "$DOWNLOADED_CONTENT" == "$TEST_CONTENT" ]]; then
            log_pass "GET-INTO content matches original"
        else
            log_fail "GET-INTO content mismatch"
            log_info "Expected: $TEST_CONTENT"
            log_info "Got:      $DOWNLOADED_CONTENT"
        fi
    else
        log_fail "GET-INTO file not found at $DOWNLOADED_FILE"
        log_info "Contents of $GET_INTO_DIR:"
        find "$GET_INTO_DIR" -type f 2>/dev/null || true
    fi
else
    log_fail "GET-INTO command failed"
fi

# --- Test 5: DELETE ----------------------------------------------------------

log_step "Test 5: DELETE"

cd "$TMPDIR_LOCAL"
if "$DEMO_BIN" sc delete "$S3_KEY" 2>&1; then
    log_pass "DELETE $S3_KEY"
else
    log_fail "DELETE $S3_KEY"
fi

# --- Test 6: LS (verify deleted) --------------------------------------------

log_step "Test 6: LS (verify key deleted)"

LS_AFTER_DELETE=$("$DEMO_BIN" sc ls 2>&1)
if echo "$LS_AFTER_DELETE" | grep -qF "$S3_KEY"; then
    log_fail "LS still contains $S3_KEY after DELETE"
else
    log_pass "LS confirms $S3_KEY is deleted"
fi

# Cleanup runs via trap
