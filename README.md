# Kuwait-FCHEV-IEMS

Kuwait-informed intelligent energy management for hydrogen fuel cell hybrid electric vehicles (FCHEVs): the MATLAB/Simulink plant and five-mode supervisory controller, the scripts that regenerate every result in the thesis, and the processor-in-the-loop (PIL) harness for an STM32 NUCLEO-F303RE.

Companion repository to the MSc thesis **"Kuwait-Informed Intelligent Energy Management for Hydrogen Fuel Cell Hybrid Electric Vehicles"**, Ghaneemah A. Alasfour, Abdullah Al Salem University (AASU), Kuwait, December 2026. Supervisors: Prof. Wael A. Farag (main) and Prof. Zakariya Dalala. The thesis cites release **v1.0-thesis** of this repository (Appendix E).

## What is here

| Folder | Contents |
| --- | --- |
| `model/` | `Kuwait_FCHEV_IEMS_v3.slx` — vehicle plant, climate block, IEMS controller (MATLAB Function block, 0.1 s) and naive power-following baseline; `kuwait_startup_local.m` loads the Kuwait Driving Cycle (`KDC_real.csv`) and parameters; `iems_logic_v3.m`, `battery_plant_v3.m`, `ac_from_T_v3.m`, `naive_baseline_v3.m` are the plain-text sources of the model's function blocks |
| `scripts/` | `Run_ch5_v3.m` — the 74 simulation runs of Chapter 5 (representative climates, 48-run sweep, seasons, outside-Kuwait, thermal ramps, controller comparison); `run_ablation_v3.m` — ablation of the climate features at 45 °C; `make_ch5_figures_v3.m` — every Chapter 5 figure; `fix_soc_correction.m` — SAE J2711 SOC correction applied to all runs |
| `results/` | `ch5_v3_results.mat` (every run), `ablation_results.mat`, LaTeX table rows, and the figures as printed in the thesis |
| `pil/` | `Kuwait_FCHEV_IEMS_v3_PIL.slx` and the MATLAB side of the PIL loop: `pil_step.m` (one serial frame per 0.1 s step), `pil_replay_test.m` (open-loop replay, 36,002 steps), `pil_closed_loop.m` (board driving the Simulink plant); recorded results |
| `firmware/` | STM32CubeIDE project for the NUCLEO-F303RE: the IEMS compiled to C (float32), USART frame handler, DWT cycle counter |
| `thesis/` | Model change log and the response to the examiners |

## Requirements

MATLAB R2024b with Simulink (Stateflow is not required). For PIL: STM32CubeIDE 1.16 or later, a NUCLEO-F303RE (Cortex-M4F, 72 MHz) and the MATLAB serial port used in `pil/pil_step.m` (`/dev/cu.usbmodem1403` on macOS; change it for your machine).

## Reproduce the thesis results

```matlab
cd model
kuwait_startup_local            % loads KDC, parameters and the workspace
open_system('Kuwait_FCHEV_IEMS_v3')
run('../scripts/Run_ch5_v3.m')         % ~10 min: writes results/ch5_v3_results.mat and prints table rows
run('../scripts/fix_soc_correction.m') % SOC-corrected hydrogen for every run (SAE J2711)
run('../scripts/run_ablation_v3.m')    % ~8 min: Table 5.4, climate features on/off at 45 °C
run('../scripts/make_ch5_figures_v3.m')
```

Headline numbers (Kuwait Driving Cycle, 1800 s, 23.9 km, SOC₀ = 60 %):

| Case | H₂ simulated (SOC-corrected), g | kg/100 km | D_FC |
| --- | --- | --- | --- |
| 20 °C temperate baseline | 172.8 (168.6) | 0.71 | — |
| 35 °C Kuwait mild | 229.4 (226.8) | 0.95 | — |
| 45 °C Kuwait extreme, IEMS | 276.5 (272.3) | 1.14 | 0.0588 |
| 45 °C, IEMS without climate features | 273.0 (271.9) | — | 0.0623 |
| 45 °C, naive power-following | 304.8 (287.4) | 1.20 | 0.0638 |

PIL on the NUCLEO-F303RE: 0 mode mismatches over 36,002 replayed steps, FC_ref within 0.015 W; closed loop 276.47 g H₂ and SOC_end 64.809 % on both board and MATLAB; worst-case execution time 3.4 µs per step (243 cycles, −O2), 7.4 kB flash, 1.8 kB RAM.

## Citation

```bibtex
@mastersthesis{alasfour2026kuwait,
  author = {Alasfour, Ghaneemah A.},
  title  = {Kuwait-Informed Intelligent Energy Management for Hydrogen Fuel Cell Hybrid Electric Vehicles},
  school = {Abdullah Al Salem University},
  year   = {2026},
  note   = {Code: \url{https://github.com/GAlAsfour/Kuwait-FCHEV-IEMS}, release v1.0-thesis}
}
```

Related papers: G. A. Alasfour, W. A. Farag, Z. Dalala, "Multi-Mode Supervisory Energy Management for Fuel Cell Hybrid Electric Vehicles Under Kuwait Extreme Climate Conditions," *IECON 2026*, Doha; and "Predictive Climate-Aware IEMS for FCHEVs Under Kuwait Extreme Summer Conditions," *ICAIGE 2026*.

## Licence

MIT — see `LICENSE`. The Kuwait Driving Cycle data are reproduced from Otkur and Doust (2023); please cite the original work when you use them.
