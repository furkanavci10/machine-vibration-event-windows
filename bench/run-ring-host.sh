#!/bin/sh
set -eu
mkdir -p build
cmake -S . -B build/host >/dev/null
cmake --build build/host >/dev/null
build/host/command_wire data/ring-commands.trace build/ring-host.mem 7
iverilog -g2005 -s ring_host_tb -o build/ring-host bench/bridge_probe.v bench/ring_host_tb.v
vvp build/ring-host +host="${1:-1}"
