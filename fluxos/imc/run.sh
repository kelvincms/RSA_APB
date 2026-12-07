#!/bin/bash
cd "$(dirname "$0")"
set -e

./merge_uvm.sh
./merge_sdf.sh
./report.sh