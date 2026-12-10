# incremental reroute while overflow remains in the design
source "helpers.tcl"
read_lef "Nangate45/Nangate45.lef"
read_def "gcd.def"

set_routing_layers -signal metal2-metal4
foreach layer {metal2 metal3 metal4} {
  set_global_routing_region_adjustment {40 40 60 60} \
    -layer $layer -adjustment 1.0
}

global_route -allow_congestion -verbose

global_route -start_incremental -allow_congestion
set block [ord::get_db_block]
# Two cells far from the congested region and one inside it.
foreach name {buffer36 buffer48 _537_} {
  set inst [$block findInst $name]
  lassign [$inst getLocation] x y
  $inst setLocation [expr { $x + 2000 }] $y
}
global_route -end_incremental -allow_congestion -verbose

set guide_file [make_result_file incremental_overflow.guide]
write_guides $guide_file

diff_files incremental_overflow.guideok $guide_file
