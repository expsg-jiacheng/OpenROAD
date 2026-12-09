# set_layer_rc -usage_resistance/-usage_capacitance in global-route estimates
source "helpers.tcl"
read_lef Nangate45/Nangate45.lef
read_liberty Nangate45/Nangate45_typ.lib
read_def gcd.def

create_clock -name clk -period 0.5 [get_ports clk]
source Nangate45/Nangate45.rc
set_routing_layers -signal metal2-metal10
set_global_routing_layer_adjustment metal2-metal10 0.5
global_route

proc report_estimate { } {
  estimate_parasitics -global_routing
  report_net -digits 3 clk
  report_worst_slack -digits 3
}

puts "# Layer RC only"
report_estimate

puts "# Usage-dependent RC"
foreach layer {metal2 metal3 metal4 metal5 metal6} {
  set_layer_rc -layer $layer -usage_resistance 2e-3 -usage_capacitance 0.08
}
report_layer_rc
report_estimate

puts "# Usage-dependent RC, two threads"
set_thread_count 2
report_estimate
set_thread_count 1

puts "# Usage-dependent resistance only"
foreach layer {metal2 metal3 metal4 metal5 metal6} {
  set_layer_rc -layer $layer -usage_resistance 0.05
}
report_estimate

puts "# Usage-dependent RC set to zero"
foreach layer {metal2 metal3 metal4 metal5 metal6} {
  set_layer_rc -layer $layer -usage_resistance 0 -usage_capacitance 0
}
report_layer_rc
report_estimate

set_layer_rc -via via1 -resistance 5e-3 -usage_resistance 1e-3
catch { set_layer_rc -layer metal2 } error
puts $error
