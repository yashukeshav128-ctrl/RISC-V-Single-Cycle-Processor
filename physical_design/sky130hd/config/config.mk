export DESIGN_NICKNAME = riscv_sram
export DESIGN_NAME = riscv_cpu_sram
export PLATFORM = sky130hd

export VERILOG_FILES = $(sort $(wildcard $(DESIGN_HOME)/src/riscv_sram/*.sv))

export SYNTH_HDL_FRONTEND = slang

export SDC_FILE = $(DESIGN_HOME)/$(PLATFORM)/$(DESIGN_NICKNAME)/constraint.sdc

export CORE_UTILIZATION = 40

export PLACE_DENSITY_LB_ADDON = 0.20

export TNS_END_PERCENT = 100

export REMOVE_ABC_BUFFERS = 1
export SYNTH_MEMORY_MAX_BITS = 8192
export SYNTH_MOCK_LARGE_MEMORIES = 0
