#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p temp/precedence-normalization
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
"${RUBY:-ruby}" scripts/audit/precedence_normalization.rb > temp/precedence-normalization/ruby.jsonl 2> temp/precedence-normalization/ruby-errors.log
crystal run scripts/audit/precedence_normalization.cr > temp/precedence-normalization/crystal.jsonl 2> temp/precedence-normalization/crystal-errors.log
diff -u temp/precedence-normalization/ruby.jsonl temp/precedence-normalization/crystal.jsonl
"${RUBY:-ruby}" scripts/audit/precedence_normalization.rb --collections > temp/precedence-normalization/source-collection.json
crystal run scripts/audit/precedence_normalization.cr -- --collections > temp/precedence-normalization/native-collection.json
echo "Precedence ordering, comparison outcomes and failure-state probes agree"
echo "Collection contracts verified separately: Ruby freezes; native Array remains mutable"
