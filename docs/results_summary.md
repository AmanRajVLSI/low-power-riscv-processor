# Results Summary

SAIF-based dynamic power analysis was performed in AMD Vivado for all four design versions.

| Design Version | Total Power (W) | Dynamic Power (W) | Static Power (W) | Dynamic Power Saving |
|---|---:|---:|---:|---:|
| Baseline | 0.078 | 0.008 | 0.070 | 0% |
| Enable Control | 0.073 | 0.003 | 0.070 | 62.5% |
| Data Gating | 0.073 | 0.003 | 0.070 | 62.5% |
| Power Gating | 0.072 | 0.002 | 0.070 | 75.0% |

The final FPGA-friendly power-gated version reduced dynamic power from `0.008 W` to `0.002 W`, achieving `75%` dynamic power reduction compared with the baseline.
