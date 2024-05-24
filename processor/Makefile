DESIGN	= sail
GB3_ROOT = /gb3-resources
BUILD_DIR = $(GB3_ROOT)/build

sail-nextpnr:
	mkdir -p $(BUILD_DIR)
	cp programs/data.hex verilog/
	cp programs/program.hex verilog/
	yosys -q -l $(BUILD_DIR)/yosys_output.txt $(GB3_ROOT)/processor/yscripts/$(DESIGN).ys
	mv $(DESIGN).blif $(BUILD_DIR)/$(DESIGN).blif
	mv $(DESIGN).json $(BUILD_DIR)/$(DESIGN).json
	nextpnr-ice40 --up5k --package uwg30 --json $(BUILD_DIR)/$(DESIGN).json --pcf pcf/$(DESIGN).pcf --asc $(BUILD_DIR)/$(DESIGN).asc -q -l $(BUILD_DIR)/nextpnr_log.txt
	icetime -p pcf/sail.pcf -P uwg30 -d up5k -t -r $(BUILD_DIR)/icetime_report.txt -j $(BUILD_DIR)/icetime_report.json -o $(BUILD_DIR)/icetime_netlist.v $(BUILD_DIR)/sail.asc
	icepack $(BUILD_DIR)/$(DESIGN).asc $(BUILD_DIR)/design.bin


clean:
	rm -f *.json *.blif *.asc *.bin
	rm -f programs/*.hex
	rm -f verilog/*.hex