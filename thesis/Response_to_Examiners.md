# Response to Examiners' Minor Comments

**Thesis:** A Simulation-Based Investigation of Kuwait-Informed Intelligent Energy Management for Hydrogen Hybrid Vehicles Using AI Techniques
**Candidate:** Ghaneemah AlAsfour

The examiners asked for a check of technical consistency and presentation: abbreviations defined at first use; consistent temperature units and time bases; verified equation numbering, symbols and figure/table cross-references; a clear distinction between simulated and SOC-corrected quantities; and complete, consistent references. Each point is addressed below. Page references are to the revised PDF.

## 1. Abbreviations defined at first use

Every abbreviation used in the thesis was listed by a script and its first occurrence checked. About forty abbreviations were not expanded at first use; each is now expanded where it first appears in running text (for example FCHEV, EMS, SOC, IEMS and AC in Chapter 1; DP, PMP, NARX, CAN, PWM and ADC in Chapter 2; KDC and LHV in Chapter 3; RAM, DWT, HAL, WCET and RMS in Chapter 5; ECU in Chapter 6). Abbreviations that appear only inside a table (ARC, TR, LCO, CP, RE, FTP-75, CLTC) are expanded in that table's caption. The one inconsistent spelling (SoC in Table 2.1) was changed to SOC, and the memory unit KB in Table 5.7 was changed to kB to match the rest of the chapter. The List of Abbreviations was brought into line with the text: nineteen entries were added and seven entries that no longer occur in the text were removed.

## 2. Temperature units and time bases

A single convention is now stated in Section 3.7 and applied throughout: ambient temperature is quoted in degrees Celsius in text and tables, the model and controller equations operate on the same quantity in kelvin (T[K] = T[°C] + 273.15), and temperature differences and rates are in K and K/s. The air-conditioning law (Eq. 3.15) previously mixed the two, with the ambient temperature in °C while the neighbouring battery-efficiency equation used kelvin; it is now written in kelvin with the Celsius equivalents of its break points given in the text, and the 308 K and 313 K controller thresholds are stated with their Celsius equivalents (35 and 40 °C). The symbol for ambient temperature was T_amb in Chapter 3 and T_ambient in Chapters 4–5 and the List of Symbols; it is T_ambient everywhere now. The same paragraph in Section 3.7 states the time bases: the drive cycle is 1800 s, the supervisory controller runs at a fixed 0.1 s step (10 Hz), the plant is integrated by the variable-step solver between controller steps, and all logged signals are resampled to the 0.1 s controller grid before any result is computed.

## 3. Equations, symbols and cross-references

All equation, figure, table and section labels were checked by script against the compiled numbering. Two defects were found and fixed: a duplicated figure label (fig:ems_taxonomy was used for both Figure 1.11 and Figure 2.2, so one reference pointed to the wrong figure), and the Appendix A description of the controller code, which cited Equations 4.1–4.7 although the code also implements the anticipatory layer of Equations 4.8–4.10. Fourteen figures and four tables (Figures 1.3, 1.11 and 2.9, all seven Chapter 3 figures, Figures 5.1, 5.3, 5.4 and 5.5, and Tables 1.1, 5.2, 5.6 and A.1) were not referred to in the text; each is now cited by \ref at the point where it is discussed. Section cross-references in Chapters 2 and 6 and in the Appendix that had drifted after Section 5.8 was inserted were corrected. Every equation is numbered by chapter and every symbol used in an equation appears in the List of Symbols.

## 4. Simulated versus SOC-corrected hydrogen

This comment led to the one substantive correction in the revision. Checking the definition exposed a sign error in the post-processing script: the SOC correction was *adding* the energy stored in the battery over a cycle instead of subtracting it, so a run that ended with a fuller battery was penalised rather than credited, contrary to the SAE J2711 net-energy-change convention that the thesis cites. The correction has been applied to every SOC-corrected figure in Chapter 5 and the Appendix (the simulated figures are unaffected), the figures that display corrected values were regenerated, and the convention is now stated explicitly at the start of Chapter 5:

- H2 (simulated) = E_FC / (η_FC · LHV)
- H2 (SOC-corrected) = (E_FC − ΔSOC · E_batt) / (η_FC · LHV), with ΔSOC = SOC(1800 s) − SOC(0), positive when the battery ends fuller.

Tables give the simulated value first and the SOC-corrected value in parentheses; the kg/100 km column and every comparison between configurations use the SOC-corrected value. The consequences for the reported results are:

| Quantity | Before | After |
|---|---|---|
| IEMS vs naive power-following, 45 °C, hydrogen | −13 % (corrected) / −9 % (simulated) | −5 % (corrected) / −9 % (simulated) |
| IEMS vs naive, cycling-stress index | −8 % | −8 % (unchanged) |
| European baseline → Kuwait extreme summer | 0.74 → 1.17 kg/100 km | 0.71 → 1.14 kg/100 km (+61 %) |
| Kuwait seasonal range | 0.69–1.28 kg/100 km | 0.66–1.25 kg/100 km |
| Lifetime saving, IEMS vs naive (200,000 km) | 350 kg H2, 3.8 t CO2e (grey) | 126 kg H2, 1.4 t CO2e (grey) |
| Grey → green hydrogen, lifetime emissions | −85 % | −85 % (unchanged) |

The conclusions are unchanged in direction: the IEMS still uses less hydrogen and imposes less cycling stress than naive power-following, hydrogen consumption still rises by about 60 % between the European baseline and Kuwait extreme summer, and the hydrogen production pathway remains by far the larger lever on lifetime emissions. The size of the fuel saving attributable to the supervisory strategy is smaller than first reported, and the text in Sections 5.4, 5.6, 5.9 and 6.1–6.2 and the Abstract now gives the simulated and corrected figures side by side. The naive baseline's apparent 13 % disadvantage arose partly from its battery ending 20 percentage points fuller, which the corrected measure now credits.

## 5. References

All 51 entries were checked against publisher or repository records. A DOI has been added to every entry (including the four that had none), and incomplete bibliographic details were completed: volume and article numbers for Alshawaf et al. (2025), Campos et al. (2024), Coskun et al. (2024), Méndez et al. (2025) and Tian et al. (2024), and the issue and article number for Riegelbeck et al. (2026). Four DOIs in the working bibliography pointed to other papers (Coskun et al., Jia et al., Méndez et al. 2025, Tian et al.) and were corrected. The in-text citations were checked by script against the reference list: every cited key has an entry and every entry is cited at least once.

---

# Response to the Second Examiner's Comments

**1. Scientific contribution relative to conventional rule-based EMS.** A new Section 4.2.3, *Relation to Established Supervisory Control*, states explicitly which parts of the controller are established practice (the load-following, charge-sustaining base; the SOC-threshold Modes 2 and 4 with hysteresis; gain scheduling as a technique) and which are contributions of the thesis (the climate-reactive Mode 3, which conditions on ambient temperature and auxiliary load jointly with an SOC-tapered offset, and the anticipatory Mode 5, which acts on the filtered rate of change of ambient temperature — neither found in the FCHEV supervisory literature reviewed in Chapter 2). The section concludes that the contribution is a climate-aware supervisory *structure* evaluated under Kuwait conditions and validated on hardware, not a new control-theoretic method. Chapter 6 (Section 6.1) was revised to the same effect.

**2. Critical discussion of the 13 % / 8 % improvement.** First, as reported under the first examiner's comments, checking the SOC-corrected quantities exposed a sign error; the corrected hydrogen saving over naive power-following is 9 % as simulated and 5 % SOC-corrected (the 8 % cycling-stress reduction is unchanged). Second, a new Section 5.4.1, *What the Baseline Can and Cannot Show*, states the two limitations the examiner identifies: naive power-following is a weak baseline (the gain is over no supervisory logic, not over the state of the art), and the original three-configuration table could not separate the climate features from the charge-sustaining base because the Mode-1-only run was at a different temperature. To provide the direct comparative evidence requested, an ablation was added (Table 5.4): the IEMS at 45 °C with Mode 3 removed, and with Modes 3 and 5 removed and T_fac = 1 (a conventional charge-sustaining supervisor), alongside the naive baseline; and Mode 5 with and without on the 25→38 °C ramp. The result: on the charge-neutral measure the three IEMS variants use the same hydrogen (271.9–273.2 g) against 287.4 g for naive power-following, so the hydrogen saving belongs entirely to the conventional charge-sustaining base; the climate features reduce the cycling-stress index from 0.0623 to 0.0588 (about three-quarters of the gap to naive), and Mode 5 on the ramp changes the timing of the stack ramp but not hydrogen. The text now states this plainly and does not credit the climate logic with any fuel saving. A corresponding limitation was added to Section 6.3.

**3. Justification of modelling assumptions and limits of the simulation approach.** Table 3.1 was rewritten with a *Basis* entry for every parameter, and three justification paragraphs follow it (fuel-cell efficiency: constant 55 % within the 50–60 % net range of automotive PEM systems, with the ±5-point load dependence and its effect on absolute figures stated; battery: 0.95 one-way efficiency, the illustrative thermal slope, the 0.80 floor, and the deliberate 80 kW discharge limit; air-conditioning law: placed at the severe end of the Kuwait measurements of Section 2.5.3). A new Section 3.8.1, *Limitations of the simulation-based approach*, states what the quasi-static plant, single drive cycle and generic vehicle parameters allow the conclusions to claim: the directions of the effects are expected to transfer, the magnitudes are not. Section 6.3 refers to it.

**4. Kuwait-specific literature.** A new Section 2.5.3 reviews six Kuwait-specific studies (Hamwi et al. 2022a, b — logged and road-tested BEV energy use and range in Kuwait heat; Alrajhi et al. 2024; Ottesen et al. 2025 — adoption and summer performance; Merlone et al. 2019 — the WMO-verified 53.9 °C Mitribah record; Alahmad et al. 2020 — Kuwait land-surface temperatures and the night-time urban heat island). The section uses their numbers (22 % energy penalty at 40 °C, 25 % summer range loss, traction share falling to 64 % above 30 °C) to anchor the auxiliary-load law of Chapter 3, and states the distinction of the present work: those studies measure battery electric vehicles and propose no controller; this thesis supplies the control layer and evaluates it under the conditions they measured. All six references were verified and carry DOIs.

**5. "Fuzzy-adaptive" terminology.** The examiner is right: Equations 4.6–4.7 are gain scheduling, and no membership functions, rule base or defuzzification are implemented. The term "fuzzy-adaptive" has been removed throughout (Chapters 1, 4 and 5, Table 5.3, and the Abstract) and replaced by "temperature-scheduled"; Section 4.2.2 now states explicitly that Mode 1 is a deterministic scheduled gain and that the controller as a whole is a deterministic rule-based supervisor.

**6. Chemical formula notation.** CO₂, N₂O, NOₓ and PM₂.₅ are now subscripted in all running text, captions, tables and the List of Abbreviations (the figure files already used subscripts).

**7. Citation style.** The thesis now uses a single author–year style throughout (natbib, as configured by the AASU template): textual citations as "Quan et al. (2024)" via \citet and parenthetical citations as "(Quan et al., 2024)" via \citep, multiple references separated by semicolons, and no numbered citations remain. The 60 places that combined an author–year expression with a numbered citation in the same sentence were converted, 27 redundant duplicate citations were removed, author–year labels were added to all 57 reference entries, and same-author same-year entries are disambiguated (Khan et al. 2023a/b; Li et al. 2026a/b; Hamwi et al. 2022a/b). Every in-text citation was checked by script against the reference list and every entry is cited.

**8. Abbreviations.** Addressed under the first examiner's comment 1; EMS is now defined at its first use in Section 1.1 as "energy management system (EMS)" and the List of Abbreviations entry was aligned with it. The Abstract was revised to define each abbreviation at first use.

**9. Figure 2.8.** The figure (PCA loadings and PM₂.₅ source contributions from Aldekheel et al., 2024) is now set as a full-page landscape figure at text-height width, roughly 1.5× its previous size, so the panel text is legible.

**10. Figure 3.2.** The top-level Simulink diagram is now a full-page landscape figure.

**11. Table 3.1.** Rewritten (see comment 3). The battery-efficiency row now gives Equation 3.12 in full, including the 0.80 lower limit and the 308 K break point, and every row states its basis and units consistent with the model equations.

**12. Table 4.1.** The single "ΔP" row was split into four rows that distinguish the fixed offsets (Mode 2: +15 kW; Mode 4: −15 kW) from the variable ones (Mode 3: 0 to +5 kW scaled by (0.65 − SOC)/0.10, Eq. 4.4; Mode 5: 0 to +5 kW scaled by (dT/dt)/0.15, Eq. 4.9), and a row for the Mode 1 temperature-scheduled gain T_fac (Eq. 4.7) was added.

**13. Availability of model, scripts and data.** Appendix E now contains an *Availability* statement giving the public repository address (GitHub, release v1.0-thesis) where the complete Simulink model, MATLAB Function sources, all scripts of Table A.3, the saved results, the Kuwait drive-cycle data and the STM32 firmware are archived, and notes that the same package was supplied to the committee as supplementary material. Section 3.2 refers to it.
