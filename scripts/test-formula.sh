#!/usr/bin/env bash
# Builds formulae of the installed joelee/oss tap from source, then tests and
# audits them, on macOS or Linux.
#
#   scripts/test-formula.sh FORMULA...
#
# The Test Formula workflow runs this for each formula it tests. Run it by
# hand on a Mac when GitHub had no macOS runner, from the tap's own folder
# (docs-release.md, Test on a Mac by hand).
#
# A formula that is already installed is upgraded or rebuilt. Each formula
# stays installed afterwards. The script stops at the first failure.
#
# It works with the Bash 3.2 that macOS has.
set -euo pipefail

tap=joelee/oss
repo=$(cd "$(dirname "$0")/.." && pwd -P)

fail() {
    echo "test-formula: $*" >&2
    exit 1
}

[ $# -ge 1 ] || fail "usage: scripts/test-formula.sh FORMULA..."
command -v brew >/dev/null || fail "needs Homebrew (brew) on the PATH"
if [ "$(uname -s)" = Darwin ] && [ "$(uname -m)" != arm64 ]; then
    fail "needs an Apple silicon Mac: Homebrew has no ready-made Rust for Intel"
fi

tap_dir=$(brew --repository "$tap")
[ -d "$tap_dir" ] || fail "the tap is not installed: run 'brew tap $tap', then 'brew trust $tap'"
for formula in "$@"; do
    [ -f "$tap_dir/Formula/$formula.rb" ] || fail "the tap has no formula $formula"
    # Homebrew builds the tap's formula, whatever checkout this script is in.
    cmp -s "$repo/Formula/$formula.rb" "$tap_dir/Formula/$formula.rb" ||
        fail "$repo and the installed tap differ in Formula/$formula.rb; run the tap's own copy, $tap_dir/scripts/test-formula.sh"
done

# An update part way through could change the formula under test.
export HOMEBREW_NO_AUTO_UPDATE=1

for formula in "$@"; do
    name="$tap/$formula"
    echo "==> $name: install from source"
    if ! brew list --formula "$formula" >/dev/null 2>&1; then
        brew install --build-from-source "$name"
    elif [ -n "$(brew outdated --formula --quiet "$name" || true)" ]; then
        brew upgrade --build-from-source "$name"
    else
        brew reinstall --build-from-source "$name"
    fi
    echo "==> $name: test"
    brew test "$name"
    echo "==> $name: audit"
    brew audit --strict "$name"
    echo "==> $name $(brew list --versions "$formula" | cut -d' ' -f2-): passed on $(uname -s) $(uname -m)"
done
