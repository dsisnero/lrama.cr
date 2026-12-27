#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p temp
scratch=$(mktemp -d "$PWD/temp/sample-generation.XXXXXX")
ruby_command="${RUBY:-ruby}"
if [[ -z "${RUBY:-}" && -x "$HOME/.local/share/mise/installs/ruby/latest/bin/ruby" ]]; then
  ruby_command="$HOME/.local/share/mise/installs/ruby/latest/bin/ruby"
fi
if [[ "$ruby_command" == */* ]]; then
  export PATH="$(dirname "$ruby_command"):$PATH"
fi
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1

# The leaf file rule must own its output directory. No build target has made it.
test ! -d "$scratch/ruby"
make TMP_DIR="$scratch/ruby" samples-ruby-gen > "$scratch/generate.log" 2>&1 || {
  cat "$scratch/generate.log"
  exit 1
}
for name in calc json sql parse; do
  test -f "$scratch/ruby/$name.c"
  test -f "$scratch/ruby/$name.h"
done
make TMP_DIR="$scratch/ruby" samples-ruby-build > "$scratch/build.log" 2>&1 || {
  cat "$scratch/build.log"
  exit 1
}
echo "Four Ruby/C sample headers, sources and binaries build with an initially absent output directory."
