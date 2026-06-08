# Helper procedure for the revised three-stage pipelined RISC-V project.

set target_part "xc7a35tcpg236-1"

proc run_pipeline_stage {stage_name rtl_dir report_dir power_prefix} {
    global target_part

    set project_dir "./vivado_pipeline_${stage_name}"
    set report_dir_abs [file normalize $report_dir]
    file mkdir $report_dir_abs
    set saif_file [file join $report_dir_abs "${power_prefix}.saif"]

    if {[current_project -quiet] ne ""} {
        close_project
    }

    create_project "pipeline_riscv_${stage_name}" $project_dir -part $target_part -force
    add_files [glob ./$rtl_dir/*.v]
    add_files ./$rtl_dir/riscv_defs.vh
    add_files ./$rtl_dir/pipeline_config.vh
    add_files -fileset constrs_1 ./constraints_pipeline/pipeline.xdc
    add_files -fileset sim_1 ./tb_pipeline/tb_pipeline_core.v

    set_property top pipeline_core [current_fileset]
    set_property top tb_pipeline_core [get_filesets sim_1]
    set_property include_dirs ./$rtl_dir [current_fileset]
    set_property include_dirs ./$rtl_dir [get_filesets sim_1]

    update_compile_order -fileset sources_1
    update_compile_order -fileset sim_1

    launch_simulation
    restart
    open_saif $saif_file
    log_saif [get_objects -r /tb_pipeline_core/dut/*]
    run 2500ns
    close_saif
    close_sim

    launch_runs synth_1 -jobs 4
    wait_on_run synth_1
    open_run synth_1
    report_utilization -file [file join $report_dir_abs "${power_prefix}_utilization_synth.rpt"]

    launch_runs impl_1 -to_step route_design -jobs 4
    wait_on_run impl_1
    open_run impl_1
    report_utilization -file [file join $report_dir_abs "${power_prefix}_utilization_impl.rpt"]
    report_timing_summary -file [file join $report_dir_abs "${power_prefix}_timing_impl.rpt"]

    if {[catch {read_saif -strip_path tb_pipeline_core/dut $saif_file} msg]} {
        puts "SAIF load with strip path failed: $msg"
        read_saif $saif_file
    }
    report_power -file [file join $report_dir_abs "${power_prefix}_power_impl_saif.rpt"]

    puts "Completed pipeline stage: $stage_name"
    puts "Reports: $report_dir_abs"
}
