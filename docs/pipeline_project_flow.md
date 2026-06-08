# Revised Project Flow: 3-Stage Pipelined RISC-V Processor

## Revised Aim

The project now demonstrates that dynamic power dissipation can be reduced by progressively applying low-power techniques to a simple three-stage pipelined RISC-V processor.

## Processor Style

The design uses a small RV32I-lite three-stage pipeline:

1. **IF - Instruction Fetch**
   - Program counter update
   - Instruction memory read
   - IF/ID pipeline register
2. **ID/EX - Decode and Execute**
   - Register read
   - Immediate generation
   - ALU operation
   - Branch decision
3. **MEM/WB - Memory and Write Back**
   - Data memory access
   - Register write-back

The test program includes NOPs to keep the pipeline simple and avoid forwarding/hazard complexity.

## Four Required Reports

| Stage | Folder | Report Goal |
|---|---|---|
| Baseline processor | `pipeline_baseline/` | Ungated three-stage pipeline reference |
| Enable control | `pipeline_enable_control/` | Stops pipeline updates after program completion |
| Data gating | `pipeline_data_gating/` | Adds operand/data isolation on inactive paths |
| Power gating | `pipeline_power_gating/` | FPGA-friendly block sleep/isolation after completion |

## Important Note About Power Gating

In a normal FPGA project, true transistor-level power gating is not available to user RTL. Therefore, this project implements **FPGA-friendly power gating behavior** using block sleep/isolation:

- inactive instruction fetch is isolated,
- inactive register reads are forced to zero,
- inactive memory reads are forced to zero,
- pipeline update activity is stopped after completion.

This is suitable for demonstrating reduced **dynamic power** in Vivado power reports.

## Expected Report Story

The final comparison should focus on dynamic power:

```text
Baseline dynamic power > Enable-control dynamic power > Data-gating dynamic power > Power-gating dynamic power
```

Static power may stay almost constant because it mostly depends on the FPGA device.
