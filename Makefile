PYTHON   ?= python3
IVERILOG ?= iverilog
VVP      ?= vvp
BUILD    ?= build

RTL := hw/rtl/top.v hw/rtl/soc.v hw/rtl/bram.v hw/rtl/timer.v hw/rtl/uart_tx.v hw/rtl/vexriscv.v

BIN ?= sw/hello_jlink/hello_jlink.bin

.PHONY: all check test lint sim hex clean

all: check

check: test lint sim

test:
	$(PYTHON) -m unittest discover -s tools/tests -v

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/tb_timer.vvp: hw/sim/tb_timer.v hw/rtl/timer.v | $(BUILD)
	$(IVERILOG) -g2012 -Wall -o $@ $^

$(BUILD)/tb_uart_tx.vvp: hw/sim/tb_uart_tx.v hw/rtl/uart_tx.v | $(BUILD)
	$(IVERILOG) -g2012 -Wall -o $@ $^

$(BUILD)/tb_top.vvp: hw/sim/tb_top.v $(RTL) | $(BUILD)
	$(IVERILOG) -g2012 -Wall -o $@ $^

$(BUILD)/tb_bram.vvp: hw/sim/tb_bram.v hw/rtl/bram.v | $(BUILD)
	$(IVERILOG) -g2012 -Wall -o $@ $^

sim: $(BUILD)/tb_timer.vvp $(BUILD)/tb_uart_tx.vvp $(BUILD)/tb_bram.vvp $(BUILD)/tb_top.vvp
	cd $(BUILD) && $(VVP) tb_timer.vvp
	cd $(BUILD) && $(VVP) tb_uart_tx.vvp
	cd $(BUILD) && $(VVP) tb_bram.vvp
	cd hw/rtl && $(VVP) ../../$(BUILD)/tb_top.vvp

lint:
	$(IVERILOG) -g2012 -Wall -tnull $(RTL)

hex:
	$(PYTHON) tools/bin2hex.py $(BIN) -o hw/rtl/firmware.hex

clean:
	rm -rf $(BUILD) *.vcd hw/*.vcd
