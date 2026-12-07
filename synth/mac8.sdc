# 100 MHz target
create_clock -name clk -period 10 [get_ports clk]
set_input_delay  2 -clock clk [get_ports {in_valid clear a[*] b[*]}]
set_output_delay 2 -clock clk [get_ports {out_valid acc[*] sat}]
set_false_path -from [get_ports rst_n]
