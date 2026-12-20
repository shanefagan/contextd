# SPDX-License-Identifier: MIT
#
# Building, testing, and checking contextd.
#
#   just          list recipes
#   just check    format check, clippy, workspace tests, and systemd unit check

# List recipes
default:
    @just --list --unsorted

# Format all workspace crates
fmt:
    cargo fmt --all

# Check formatting without modifying files
fmt-check:
    cargo fmt --all -- --check

# Run Clippy with warnings as errors
lint:
    cargo clippy --workspace --all-targets -- -D warnings

# Run all workspace unit and integration tests
test:
    cargo test --workspace

# Build release binaries for the workspace
build:
    cargo build --release --workspace --locked

# Verify system and user systemd unit files
verify-units:
    #!/usr/bin/env bash
    set -euo pipefail
    units=$(ls packaging/*.service packaging/*.socket | xargs -n1 basename | paste -sd'|')
    systemd-analyze verify --man=no --recursive-errors=no packaging/*.service packaging/*.socket 2>&1 \
        | grep -E "(^|/)($units)(:| )" | grep -v "is not executable" > /tmp/contextd-verify.log || true
    user_units=$(ls packaging/user/*.service | xargs -n1 basename | paste -sd'|')
    XDG_RUNTIME_DIR=$(mktemp -d) systemd-analyze --user verify --man=no --recursive-errors=no packaging/user/*.service 2>&1 \
        | grep -E "(^|/)($user_units)(:| )" | grep -v "is not executable" >> /tmp/contextd-verify.log || true
    cat /tmp/contextd-verify.log
    ! test -s /tmp/contextd-verify.log

# Run the checks CI runs in Test & Lint
check: fmt-check lint test verify-units

# Remove build output
clean:
    rm -rf target build dist rpmbuild
