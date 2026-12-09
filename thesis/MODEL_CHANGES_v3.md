# Kuwait_FCHEV_IEMS v2 → v3: power-balance fix

Work on a copy: `Save As… Kuwait_FCHEV_IEMS_v3.slx`. Keep v2 untouched so the
old Chapter 5 numbers stay reproducible.

## Why (one paragraph for the thesis, Section 3.6)

In v2 the fuel-cell output never enters the battery model and the traction
demand never enters the discharge, so hydrogen is integrated from the
commanded reference regardless of load. At 45 °C the stack is commanded to
84.7 kW for the whole cycle while the bus needs ~25 kW; the surplus leaves
the system unaccounted for, which is where the 1271 g figure comes from.
v3 closes the balance: P_FC + P_batt = P_traction + P_AC + P_aux, with the
battery as slack bus bounded by the supervisor's Batt_ref.

## Step 1 — Fuel_Cell_System (2 edits)

1. `FC_Efficiency` gain: **0.55 → 1**. The reference is now electrical
   power at the bus; the ramp-limited value *is* the delivered power.
2. `H2_Consumption` gain: **8.33e-9 → 1.5165e-8**
   (= 1 / (0.55 × 33.3 kWh/kg × 3.6e6 J/kWh), kg per J of electrical
   output). This is the k_H2 already written in Eq. 3.9; the model was
   missing the η.

Leave `Ramp_Limiter` (±1000 W/s) and `Total_H2` as they are.

## Step 2 — Battery_System (replace the rate chain)

Delete: `Base_rate`, `AC_gain`, `Batt_gain`, `Regen_Saturation`,
`Regen_clip`, `Regen_gain`, `Total_rate`, `Negate`.
Keep: `Thermal_Lag` (on the AC path), `SOC_int` (IC = 60), `SOC_sat`
[30, 80], `To_fraction`, the inports and outports.

Add one **MATLAB Function** block, paste `battery_plant_v3.m` into it, and wire:

| block input | from |
|---|---|
| P_demand | `P_demand_in` |
| AC_load | `Thermal_Lag` output |
| P_FC | `FC_power_in` (now electrical, from Step 1) |
| Batt_ref | `Batt_power_in` |
| T_ambient | **new inport** `T_ambient_in` ← `Kuwait_Environment/T_out` |
| SOC | `SOC_sat` output (the 0–100 signal, before `To_fraction`) |

| block output | to |
|---|---|
| SOC_dot | `SOC_int` |
| P_batt | **new outport** `Batt_power_out` → `Results_Logger/Batt_power` (replace the current Batt_ref feed) |
| P_unserved | **new outport** → a To Workspace `Punserved_ts` (should integrate to ≈0 kWh; if not, the FC_MAX or Batt limits are binding, report it) |
| P_loss | **new outport** → To Workspace `BattLoss_ts` |

The algebraic loop SOC → block → SOC_int → SOC is broken by the integrator,
so no Memory block is needed.

## Step 3 — IEMS_Controller/IEMS_Logic

Replace the function body with `iems_logic_v3.m`. Inputs and outputs are
unchanged, so no rewiring. Set the block's sample time to **0.1** (Block
Parameters → Sample time) so the persistent low-pass state is consistent
with the PIL step.

## Step 4 — Naive baseline for Table 5.3

Add a second MATLAB Function (or just a Sum block) producing
`FC_ref = max(0, P_demand) + 1000·AC_load`, `Batt_ref = 80000`, and route it
through the existing `Strategy_Switch`. That is the honest power-following
comparator: it has no SOC logic, so the battery only buffers transients.

## Step 5 — Kuwait_Environment

`dT_dt` currently differentiates the *constant* `T_ambient_K`, so it is
always zero in this file, and `T_noisy` is wired to nothing. Replace
`T_ambient_K` with a **From Workspace** block reading a `T_profile`
timeseries (K vs s). For the fixed scenarios, `T_profile` is a constant;
for the ramp and four-hour tests it is the profile. Feed `T_out` and
`dT_dt` from this one source, and delete the dead `T_noise` branch or
state in Section 3.7 that it exists and is disabled.

## Step 6 — Sanity checks before any results are kept

Run the 45 °C scenario with the naive baseline and check:

- H2 ≈ 0.45–0.65 kg over 23.9 km (≈ 1.9–2.7 kg/100 km). Above ~3 the
  balance is still leaking; below ~1.5 the AC or traction path is missing.
- `Punserved_ts` integral ≈ 0 kWh.
- SOC does not sit on a rail (30 or 80) for more than a few seconds.
- Energy check in the Command Window (`E_in` within 1 % of `E_out`):

```matlab
t = SOC_ts.Time; dt = [diff(t); 0];
E_fc   = sum(FC_power_ts.Data .* dt);
E_batt = sum(BattPwr_ts.Data   .* dt);          % + discharge
E_load = sum((max(PDemand_ts_LOGGER.Data,0) + 1000*4.692 + 300) .* dt);
E_regen= sum(min(PDemand_ts_LOGGER.Data,0) .* dt);
fprintf('FC %.2f + Batt %.2f = %.2f MJ ; load %.2f MJ ; regen %.2f MJ\n', ...
        E_fc/1e6, E_batt/1e6, (E_fc+E_batt)/1e6, E_load/1e6, E_regen/1e6);
```

Then run the full IEMS and expect: H2 somewhat *higher* than naive (the
protective modes pre-charge), ΔSOC *lower*, D_FC non-zero because the
load-following base now moves with demand. That is the trade-off the
thesis already claims; v3 is what lets the numbers show it.

## Parameters that are proposals, not facts (confirm, then cite)

| symbol | value | basis |
|---|---|---|
| E_batt | 1.6 kWh | Hyundai Nexo 1.56 kWh; Toyota Mirai 1.24 kWh. Use whichever you cite in Ch. 3. |
| P_aux0 | 300 W | typical 12 V standby; replaces the unexplained 0.0021 %/s |
| η_batt | 0.95 at 35 °C, −0.003/K above | illustrative; a cited Arrhenius/I²R form would be stronger |
| FC_min | 5 kW | 20 kW idle floor in v2 is high for a ~100 kW stack; adjust to the stack you cite |
| τ_base | 5 s | load-following filter; sets how much transient the battery absorbs |
| mode offsets | 15 / 5 / 15 / 5 kW | first-pass tuning; retune once the sweep runs |

## Thesis text that must change once v3 is accepted

- Eq. 3.7–3.9: FC_ref is electrical; H2 = ∫ P_FC /(η LHV).
- Eq. 3.10–3.12: replaced by the bus balance and SOC_dot above; state E_batt, P_aux0, η(T), the regen cap and the unserved-power accounting.
- Section 3.7: temperature from a profile; the lag is on the AC path only.
- Section 4.2: every FC_ref expression becomes P_base + offset; add P_base definition and Batt_ref for Mode 1 (30 kW).
- Eq. 4.6 (Mode 5): FC_ref = P_base + min(1, (dT/dt)/0.15)·ΔP_anticip, Batt_ref = 25 kW.
- Table 5.1, 5.3–5.6, Fig. 5.1–5.5: re-run.
