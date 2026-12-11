#!/bin/sh
set -eu
mkdir -p build
top=${1:-ring_pads}
rtl=${2:-bench/ring_pads.v}
yosys -Q -q -p "read_verilog $rtl; hierarchy -check -top $top; proc; select -assert-none t:\$dlatch t:\$adlatch; synth_ice40 -top $top -json build/ring.json"
nextpnr-ice40 --hx8k --package ct256 --seed 121102 --json build/ring.json --pcf bench/ring.pcf --freq 66 --asc build/ring.asc --report build/ring.report >build/ring.log 2>&1 || { cat build/ring.log; exit 1; }
grep -E 'ICESTORM_RAM:|SB_IO:|Max frequency' build/ring.log
test -s build/ring.asc
