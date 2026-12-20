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

version := `sed -n '/^\[workspace\.package\]/,/^\[/{s/^version = "\(.*\)"/\1/p;}' Cargo.toml | head -n1`

# Run the checks CI runs in Test & Lint
check: fmt-check lint test verify-units

# Set a new version everywhere it's recorded, e.g. just bump 0.11.0 "What changed"
bump new *note:
    packaging/bump-version.sh {{ new }} {{ quote(note) }}

# Fail unless TAG is v<the workspace version in Cargo.toml>
check-tag tag:
    @test "{{ tag }}" = "v{{ version }}" || { echo "tag {{ tag }}, but Cargo.toml says {{ version }}: run 'just bump'"; exit 1; }

# Remove build output
clean:
    rm -rf target build dist rpmbuild
