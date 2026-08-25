#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

mkdir -p "$ROOT_DIR/build"
cd "$ROOT_DIR/src"

# Compress Lambda handler files
zip -q -r "$ROOT_DIR/build/function.zip" .

echo "[BUILD] Successfully created deployment package at build/function.zip"
