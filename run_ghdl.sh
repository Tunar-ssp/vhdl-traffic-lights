#!/bin/sh
# Same simulation with the free GHDL simulator
set -e
cd "$(dirname "$0")"
F="src/traffic_pkg.vhd src/input_sync.vhd src/traffic_fsm.vhd src/traffic_top.vhd sim/traffic_tb.vhd"
mkdir -p build
ghdl --remove --std=93 --workdir=build >/dev/null 2>&1 || true
ghdl -a --std=93 --workdir=build $F
ghdl -e --std=93 --workdir=build -o build/traffic_tb traffic_tb
ghdl -r --std=93 --workdir=build traffic_tb --vcd=build/wave.vcd --wave=build/wave.ghw
