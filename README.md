# Low-Power RISC-V Processor Design Using RTL Activity Suppression

This repository contains a three-stage pipelined RV32I-lite RISC-V processor designed in Verilog HDL and optimized for dynamic power reduction using RTL-level activity suppression techniques.

The project compares four processor versions:

1. Baseline three-stage pipelined processor
2. Enable-control optimized processor
3. Data-gated processor
4. FPGA-friendly power-gated processor

Power analysis was performed in AMD Vivado using SAIF-based switching activity reports.

## Project Highlights

- Designed a three-stage pipelined RV32I-lite RISC-V processor in Verilog.
- Implemented instruction fetch, decode/execute, and memory/write-back stages.
- Applied enable control to suppress unnecessary pipeline updates.
- Applied data gating / operand isolation to reduce inactive datapath switching.
- Implemented FPGA-friendly power gating using block-level sleep and signal isolation.
- Automated Vivado simulation, synthesis, implementation, SAIF generation, and power report extraction using Tcl.
- Achieved 75% dynamic power reduction compared with the baseline processor.

## Power Results

| Design Version | Total Power (W) | Dynamic Power (W) | Static Power (W) | Dynamic Power Saving |
|---|---:|---:|---:|---:|
| Baseline | 0.078 | 0.008 | 0.070 | 0% |
| Enable Control | 0.073 | 0.003 | 0.070 | 62.5% |
| Data Gating | 0.073 | 0.003 | 0.070 | 62.5% |
| Power Gating | 0.072 | 0.002 | 0.070 | 75.0% |

Target device: `xc7a35tcpg236-1`  
Clock frequency: 100 MHz  
Tool: AMD Vivado

## Repository Structure

```text
.
├── rtl/
│   ├── pipeline_baseline/
│   ├── pipeline_enable_control/
│   ├── pipeline_data_gating/
│   └── pipeline_power_gating/
├── testbench/
│   └── tb_pipeline_core.v
├── constraints/
│   └── pipeline.xdc
├── scripts/
│   ├── run_pipeline_all_power.tcl
│   └── run_pipeline_power_stage.tcl
└── docs/
    └── pipeline_project_flow.md
```

## Architecture

The processor uses a simple three-stage pipeline:

| Stage | Function |
|---|---|
| IF | Program counter update and instruction fetch |
| ID/EX | Instruction decode, register read, immediate generation, ALU operation |
| MEM/WB | Data memory access and register write-back |

NOP instructions are inserted in the test program to avoid forwarding and hazard detection complexity. This keeps the focus on low-power RTL design and power analysis.

## Low-Power Techniques

### Enable Control

Enable control reduces unnecessary register and pipeline updates. This helps reduce switching activity in sequential logic and downstream combinational paths.

### Data Gating

Data gating, also called operand isolation, prevents inactive datapath values from toggling unnecessarily. In this project, inactive ALU and memory data paths are forced to stable values.

### FPGA-Friendly Power Gating

True power gating requires transistor-level sleep switches, which are not available directly through FPGA RTL. This project implements an FPGA-compatible version using block sleep and signal isolation to reduce dynamic switching activity.

## Running The Vivado Flow

Open Vivado Tcl Console from the repository root and run:

```tcl
source scripts/run_pipeline_all_power.tcl
```

The script performs:

- Project creation
- RTL simulation
- SAIF generation
- Synthesis
- Implementation up to `route_design`
- SAIF-based power report generation

## Verification

The testbench checks that the processor executes the test program correctly:

- `x3 = 30`
- `x5 = 20`
- `halted = 1`

Expected simulation message:

```text
PASS: 3-stage pipelined RV32I-lite program completed.
```

## Notes

This is an academic VLSI/FPGA design project focused on low-power RTL design and Vivado-based power analysis. The processor is RV32I-lite and is not intended to be a full industrial RISC-V implementation.
