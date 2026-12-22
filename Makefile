VERILATOR ?= verilator
.PHONY: test clean
test:
	$(VERILATOR) --binary -j 4 --timing --top-module tb rtl/*.sv sim/tb.sv
	./obj_dir/Vtb
clean:
	rm -rf obj_dir
