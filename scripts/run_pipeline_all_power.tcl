source scripts/run_pipeline_power_stage.tcl

run_pipeline_stage "baseline"       "pipeline_baseline"       "./reports_pipeline/baseline"       "baseline"
run_pipeline_stage "enable_control" "pipeline_enable_control" "./reports_pipeline/enable_control" "enable_control"
run_pipeline_stage "data_gating"    "pipeline_data_gating"    "./reports_pipeline/data_gating"    "data_gating"
run_pipeline_stage "power_gating"   "pipeline_power_gating"   "./reports_pipeline/power_gating"   "power_gating"

puts "All revised three-stage pipeline power reports completed."
