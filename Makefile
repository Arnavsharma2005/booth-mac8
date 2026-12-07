LIB_URL = https://raw.githubusercontent.com/The-OpenROAD-Project/OpenROAD-flow-scripts/master/flow/platforms/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
RTL = rtl/booth_mult8.v rtl/mac8.v

.PHONY: all sim lib synth gls gds clean
all: sim synth gls

build:
	mkdir -p build

sim: | build
	iverilog -g2005 -o build/tb_mult rtl/booth_mult8.v tb/tb_booth_mult8.v
	vvp build/tb_mult
	iverilog -g2005 -o build/tb_mac $(RTL) tb/tb_mac8.v
	vvp build/tb_mac

lib: sky130.lib
sky130.lib:
	curl -fL -o $@ $(LIB_URL)

build/sky130_pruned.lib: sky130.lib synth/prune_lib.py | build
	python3 synth/prune_lib.py sky130.lib $@

synth: build/sky130_pruned.lib
	yosys -q -l build/synth.log -s synth/synth.ys

# Same testbench, run on the synthesised netlist (zero-delay)
gls: synth
	yosys -q -s synth/cells.ys
	iverilog -g2005 -DGLS -o build/tb_gls build/mac8_netlist.v build/sky130_cells.v tb/tb_mac8.v
	vvp build/tb_gls

# Needs LibreLane (successor to OpenLane 2) and Docker or Nix
gds:
	librelane --dockerized config.json

clean:
	rm -rf build mac8.vcd
