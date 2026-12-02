#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p temp/terminal-resolution
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
"${RUBY:-ruby}" scripts/audit/terminal_resolution.rb > temp/terminal-resolution/ruby.jsonl
crystal run scripts/audit/terminal_resolution.cr > temp/terminal-resolution/crystal.jsonl
diff -u temp/terminal-resolution/ruby.jsonl temp/terminal-resolution/crystal.jsonl
echo "Terminal resolution metadata, identity, diagnostics and failure-state probes agree"
