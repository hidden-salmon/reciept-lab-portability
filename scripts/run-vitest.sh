#!/usr/bin/env bash
# usage: run-vitest.sh install <outdir>                       (run under the install node, 24)
#        run-vitest.sh test <name> <commit> <env-label> <node-version> <outdir>   (run under the node under test)
# Install and test are separated so a package manager that needs a newer node than the one under test
# does not mask the suite's own behaviour on that node.
set -u
mode=$1; shift
if [ "$mode" = install ]; then
  out=$1; mkdir -p "$out"
  {
    node -v; npm -v
    if [ -f pnpm-lock.yaml ]; then
      pv=$(node -p "((require('./package.json').packageManager||'pnpm@9').split('@')[1]||'9').split('+')[0]")
      npm install -g "pnpm@$pv" && pnpm -v && pnpm install --frozen-lockfile
    elif [ -f package-lock.json ]; then npm ci
    elif [ -f yarn.lock ]; then npx -y yarn@1 install --frozen-lockfile
    else npm install; fi
  } > "$out/setup.log" 2>&1 && echo ok > "$out/install_status" || echo install-failed > "$out/install_status"
  exit 0
fi
name=$1; commit=$2; label=$3; nodev=$4; out=$5
mkdir -p "$out"
started=$(date -u +%s)
setup=$(cat "$out/install_status" 2>/dev/null || echo install-failed)
verdict=error
if [ "$setup" = ok ]; then
  # run the test runner directly under the node under test (no package manager in the loop)
  node ./node_modules/vitest/vitest.mjs run --reporter=json --outputFile="$out/vitest.json" > "$out/stdout.txt" 2> "$out/stderr.txt"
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
