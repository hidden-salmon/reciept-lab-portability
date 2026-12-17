#!/usr/bin/env bash
# usage: status.sh <context> <outdir>  — posts the verdict as a commit status of THIS repo (never fails the job)
ctx=$1; out=$2
v=$(cat "$out/verdict" 2>/dev/null || echo error)
case $v in pass) st=success;; fail) st=failure;; *) st=error;; esac
n=""
if [ -f "$out/raw.txt.gz" ]; then n=$(gunzip -c "$out/raw.txt.gz" | grep -c '"type": "test", "name".*"event": "failed"'); n=" failed_tests=$n"; fi
gh api -X POST "repos/$GITHUB_REPOSITORY/statuses/$GITHUB_SHA" -f state="$st" -f context="$ctx" \
  -f description="verdict=$v$n" -f target_url="$GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID" > /dev/null 2>&1 || true
exit 0
