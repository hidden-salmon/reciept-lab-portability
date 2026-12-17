#!/usr/bin/env bash
# usage: run-vitest.sh <name> <commit> <env-label> <node-version> <outdir>
set -u
name=$1; commit=$2; label=$3; nodev=$4; out=$5
mkdir -p "$out"
started=$(date -u +%s)
setup=ok
{
  node -v; npm -v
  if [ -f pnpm-lock.yaml ]; then
    pv=$(node -p "((require('./package.json').packageManager||'pnpm@9').split('@')[1]||'9').split('+')[0]")
    npm install -g "pnpm@$pv" && pnpm -v && pnpm install --frozen-lockfile
  elif [ -f package-lock.json ]; then npm ci
  elif [ -f yarn.lock ]; then npx -y yarn@1 install --frozen-lockfile
  else npm install; fi
} > "$out/setup.log" 2>&1 || setup="install-failed"
verdict=error
if [ "$setup" = ok ]; then
  if [ -f pnpm-lock.yaml ]; then runner="pnpm exec"; else runner="npx"; fi
  $runner vitest run --reporter=json --outputFile="$out/vitest.json" > "$out/stdout.txt" 2> "$out/stderr.txt"
  rc=$?
  echo "$rc" > "$out/exit_code"
  if [ -s "$out/vitest.json" ]; then if [ $rc -eq 0 ]; then verdict=pass; else verdict=fail; fi; fi
fi
ended=$(date -u +%s)
cat > "$out/meta.json" <<JSON
{"name":"$name","commit":"$commit","env":"$label","runner_os":"${RUNNER_OS:-}","runner_arch":"${RUNNER_ARCH:-}","image":"${ImageOS:-}-${ImageVersion:-}","node_requested":"$nodev","node":"$(node -v 2>/dev/null)","setup":"$setup","verdict":"$verdict","started":$started,"ended":$ended,"run_id":"${GITHUB_RUN_ID:-}","kind":"vitest"}
JSON
echo "$verdict" > "$out/verdict"
exit 0
