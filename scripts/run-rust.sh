#!/usr/bin/env bash
# usage: run-rust.sh <name> <commit> <env-label> <toolchain: stable|msrv> <outdir>
# Runs from the root of the checked-out upstream repository. Always exits 0 (rule R2).
set -u
name=$1; commit=$2; label=$3; tc=$4; out=$5
mkdir -p "$out"
started=$(date -u +%s)
if [ "$tc" = msrv ]; then
  tc=$(grep -m1 '^rust-version' Cargo.toml | sed -E 's/.*"([0-9.]+)".*/\1/')
  [ -z "$tc" ] && tc=none
fi
setup=ok
if [ "$tc" = none ]; then setup="no-rust-version"; else
  { rustup toolchain install "$tc" --profile minimal && rustup default "$tc"; } > "$out/setup.log" 2>&1 || setup="toolchain-install-failed"
fi
rustc -vV > "$out/rustc.txt" 2>&1; cargo -V >> "$out/rustc.txt" 2>&1
build=skipped; verdict=error
if [ "$setup" = ok ]; then
  # RUSTC_BOOTSTRAP=1 lets the stable libtest emit per-test JSON with timings
  RUSTC_BOOTSTRAP=1 cargo test --locked --no-fail-fast -- -Z unstable-options --format json --report-time > "$out/raw.txt" 2>&1
  rc=$?
  if grep -q '"type": *"suite"' "$out/raw.txt"; then
    if [ $rc -eq 0 ]; then verdict=pass; else verdict=fail; fi
  else verdict=error; fi
  echo "$rc" > "$out/exit_code"
fi
ended=$(date -u +%s)
cat > "$out/meta.json" <<JSON
{"name":"$name","commit":"$commit","env":"$label","runner_os":"${RUNNER_OS:-}","runner_arch":"${RUNNER_ARCH:-}","image":"${ImageOS:-}-${ImageVersion:-}","toolchain_requested":"$tc","setup":"$setup","verdict":"$verdict","started":$started,"ended":$ended,"run_id":"${GITHUB_RUN_ID:-}","kind":"rust"}
JSON
gzip -f "$out/raw.txt" 2>/dev/null || true
echo "$verdict" > "$out/verdict"
exit 0
