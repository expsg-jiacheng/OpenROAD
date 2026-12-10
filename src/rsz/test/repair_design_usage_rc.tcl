# repair_design on global-route parasitics with usage-dependent layer RC
source "helpers.tcl"
source "hi_fanout.tcl"

read_liberty Nangate45/Nangate45_typ.lib
read_lef Nangate45/Nangate45.lef
set def_file [make_result_file "repair_design_usage_rc.def"]
write_hi_fanout_def1 $def_file 16 \
  "drvr" "DFF_X1" "CK" "Q" \
  "load" "DFF_X1" "CK" "D" 30000 \
  "metal1" 1000
read_def $def_file

initialize_floorplan -die_area "0 0 150 150" \
  -core_area "0 0 150 150" \
  -site FreePDK45_38x28_10R_NP_162NW_34O

source Nangate45/Nangate45.vars
source $tracks_file

create_clock -period 1 clk1

detailed_placement

set_routing_layers -signal $global_routing_layers
set_global_routing_layer_adjustment $global_routing_layers 0.5
global_route

# A tenth of Nangate45.rc at zero usage; the rest grows with track usage.
foreach {layer res cap} {
  metal1 5.432e-03 8.494e-02
  metal2 3.574e-03 8.081e-02
  metal3 3.574e-03 7.516e-02
  metal4 1.502e-03 9.663e-02
  metal5 1.502e-03 8.394e-02
  metal6 1.502e-03 7.298e-02
  metal7 1.883e-04 1.112e-01
  metal8 1.883e-04 8.528e-02
  metal9 3.780e-05 9.063e-02
  metal10 3.780e-05 6.635e-02
} {
  set_layer_rc -layer $layer -resistance [expr { $res / 10 }] \
    -capacitance [expr { $cap / 10 }]
  set_layer_rc -layer $layer -usage_resistance [expr { $res * 4 }] \
    -usage_capacitance [expr { $cap * 4 }]
}

# The resizer's model of a routed net carries the wire RC of the estimate,
# less the wires from pins to their global-routing cells. The prima delay
# calculator keeps the estimated networks to sum them.
proc check_model_rc { drvr_pin_name } {
  set_delay_calculator prima
  estimate_parasitics -global_routing
  set drvr_pin [get_pins $drvr_pin_name]
  set net [get_nets -of_objects $drvr_pin]
  set est_res [rsz::sum_parasitic_network_resist $net]
  set est_cap [$net wire_capacitance [sta::cmd_scene] max]
  set res_ratio [expr { [rsz::buffered_net_res $drvr_pin] / $est_res }]
  set cap_ratio [expr { [rsz::buffered_net_cap $drvr_pin] / $est_cap }]
  puts [format "%s resizer/estimate resistance %.2f capacitance %.2f" \
    $drvr_pin_name $res_ratio $cap_ratio]
  check "$drvr_pin_name resistance within 10%" \
    { expr { abs($res_ratio - 1.0) < 0.1 } } 1
  check "$drvr_pin_name capacitance within 10%" \
    { expr { abs($cap_ratio - 1.0) < 0.1 } } 1
  set_delay_calculator dmp_ceff_elmore
}
check_model_rc drvr/Q

estimate_parasitics -global_routing
set_max_transition 0.10 [current_design]
puts "Found [sta::max_slew_violation_count] slew violations"

repair_design
check "buffers inserted" { expr { [rsz::repair_design_buffer_count] > 0 } } 1

estimate_parasitics -global_routing
puts "Found [sta::max_slew_violation_count] slew violations"
check "no slew violations after repair" { sta::max_slew_violation_count } 0
exit_summary
