#!/bin/sh
# SPDX-License-Identifier: MIT
#
# Set a new version everywhere it is recorded (`just bump` runs this):
#
#   packaging/bump-version.sh 0.11.0 "Summary of changes"
#   git commit -am "Release 0.11.0"
#   git tag -a v0.11.0                 # its message becomes the release notes
#   git push origin master v0.11.0     # CI checks the tag and builds packages
#
# Updates Cargo.toml ([workspace.package], inherited by all four crates),
# Cargo.lock, packaging/debian/control, packaging/debian/changelog, and
# packaging/rpm/contextd.spec.
set -eu

[ $# -ge 1 ] || { echo "usage: $0 NEW_VERSION [CHANGE]" >&2; exit 2; }
new=$1
note=${2:-New release.}
case $new in
    [0-9]*.[0-9]*.[0-9]*) ;;
    *) echo "version must look like 1.2.3" >&2; exit 2 ;;
esac
case $new in *[!0-9.]*) echo "version must look like 1.2.3" >&2; exit 2 ;; esac

cd "$(dirname "$0")/.."
maint=${MAINTAINER:-"Shane Fagan <shane@performativenonsense.com>"}
old=$(sed -n '/^\[workspace\.package\]/,/^\[/{s/^version = "\(.*\)"/\1/p;}' Cargo.toml | head -n1)
[ -n "$old" ] || { echo "could not read [workspace.package] version from Cargo.toml" >&2; exit 1; }
[ "$old" != "$new" ] || { echo "already at $new" >&2; exit 1; }

# Cargo.toml: all four workspace crates inherit [workspace.package].version.
sed -i "/^\[workspace\.package\]/,/^\[/s/^version = \"$old\"/version = \"$new\"/" Cargo.toml

# Cargo.lock: update version for all four workspace crates.
awk -v new="$new" '
    prev ~ /^name = "(contextd|contextd-client|openrgb-contextd-bridge|contextd-focus)"$/ && /^version = / {
        $0 = "version = \"" new "\""
    }
    { print; prev = $0 }
' Cargo.lock > Cargo.lock.tmp && mv Cargo.lock.tmp Cargo.lock

# Debian control + changelog.
sed -i "s/^Version:.*/Version: $new-1/" packaging/debian/control
deb=packaging/debian/changelog
deb_note=$(printf '%s\n' "$note" | fold -s -w 72 | sed -e 's/[[:space:]]*$//' -e '2,$s/^/    /')
{
    printf 'contextd (%s-1) unstable; urgency=medium\n\n  * %s\n\n -- %s  %s\n\n' \
        "$new" "$deb_note" "$maint" "$(LC_ALL=C date -R)"
    cat "$deb"
} > "$deb.tmp" && mv "$deb.tmp" "$deb"

# RPM spec.
spec=packaging/rpm/contextd.spec
sed -i -e "s/^\(Version:[[:space:]]*\).*/\1$new/" \
       -e "s/^\(Release:[[:space:]]*\).*/\11%{?dist}/" "$spec"
entry="* $(LC_ALL=C date +'%a %b %d %Y') $maint - $new-1\\
- $note"
sed -i "/^%changelog/a\\
$entry\\
" "$spec"

echo "contextd $old -> $new. Next:"
echo "  git commit -am \"Release $new\" && git tag -a v$new   # message = release notes"
echo "  git push origin master v$new"
