set clk_name clk
set clk_port [get_ports clk]

create_clock -name $clk_name -period 20.0 $clk_port

set_clock_uncertainty 0.2 [get_clocks $clk_name]

# Input delay for reset
set_input_delay 2.0 -clock $clk_name [get_ports reset]

# Output delays
set_output_delay 2.0 -clock $clk_name [all_outputs]
