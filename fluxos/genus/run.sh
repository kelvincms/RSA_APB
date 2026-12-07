#!/bin/bash
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"

source "$DIR/../common.sh"
cd "$DIR"

mkdir -p "$GENUS_LOG_DIR"
genus -f "$DIR/file_genus.tcl" -log "$GENUS_LOG_DIR/syn"
