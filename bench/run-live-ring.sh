#!/bin/sh
set -eu
mkdir -p build
iverilog -g2005 -s live_ring_tb -o build/live-ring bench/live_ring_tb.v
vvp build/live-ring +ring="${1:-1}"
