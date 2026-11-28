#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export CRYSTAL_CACHE_DIR="${CRYSTAL_CACHE_DIR:-$PWD/.crystal-cache}"
scratch="$PWD/temp/alys-integration"
mkdir -p "$scratch"
crystal build scripts/audit/alys_smoke.cr -o "$scratch/profile"
ALYS_TRACING="file:$scratch/lrama.alys" ALYS_BACKTRACE_TYPE=name \
  ALYS_BACKTRACE_LIMIT=8 ALYS_SAMPLE_INTERVAL=bytes:0 \
  "$scratch/profile" > "$scratch/output"
printf '6 states computed\n' > "$scratch/expected"
diff -u "$scratch/expected" "$scratch/output"
bin/alys_converter "$scratch/lrama.alys" "$scratch/lrama.json"
bin/alys_converter -f pprof "$scratch/lrama.alys" "$scratch/lrama.pb.gz"
bin/alys_converter -f folded-stacks "$scratch/lrama.alys" "$scratch/lrama.folded"
python3 - "$scratch" <<'PY'
import gzip
import json
from pathlib import Path
import sys

scratch = Path(sys.argv[1])
events = json.loads((scratch / "lrama.json").read_text())
assert any(event["kind"] == "alloc" for event in events)
assert any(frame.get("name") for event in events for frame in event.get("stack", []))
assert gzip.decompress((scratch / "lrama.pb.gz").read_bytes())
assert (scratch / "lrama.folded").stat().st_size > 0
print(f"Alys traced lrama successfully: {len(events)} events; JSON, pprof, and folded stacks verified")
PY
