#!/bin/bash
cd "$(dirname "$0")"

./lint.sh

set -e

./svl-netlist.sh
