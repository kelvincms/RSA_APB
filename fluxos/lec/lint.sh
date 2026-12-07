#!/bin/bash
set -e
cd "$(dirname "$0")"
source ../common.sh

mkdir -p "${LEC_LOG_DIR}/lint"
mkdir -p "${LEC_RPT_DIR}/lint"

cat > lint.do <<EOF

set log file ${LEC_LOG_DIR}/lint/lint_read.log -replace

read design -systemverilog -golden ${RTL_FILES} -root ${TOP_MODULE}

set root module ${TOP_MODULE} -golden

set log file ${LEC_RPT_DIR}/lint/lint_rules.rpt -replace

report rule check -RTL -status FAIL -verbose

exit -force

EOF

lec -64 -nogui -dofile lint.do
