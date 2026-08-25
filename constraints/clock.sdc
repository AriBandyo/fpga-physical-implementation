# 5 ns target period = 200 MHz
create_clock -period 5.000 -waveform {0.000 2.500} clk

# Model 0.5 ns external I/O delay relative to clk
set_input_delay  -clock clk -max 0.500 [get_ports {in_valid a_bus* b_bus*}]
set_output_delay -clock clk -max 0.500 [get_ports {out_valid result*}]
