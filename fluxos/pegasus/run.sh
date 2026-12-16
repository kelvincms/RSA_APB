#!/bin/bash
# DRC e LVS de sign-off no Pegasus, sobre as saídas do 09_write_outputs.
set -e
cd "$(dirname "$0")"

./pegasus_drc.sh
./pegasus_lvs.sh
