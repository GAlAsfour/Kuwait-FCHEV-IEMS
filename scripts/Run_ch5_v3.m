%% run_ch5_v3.m -- regenerate every Chapter 5 result from Kuwait_FCHEV_IEMS_v3
%  Run from IEMS_extracted (after kuwait_startup_local). Takes ~5-10 min.
%  Produces ch5_v3_results.mat and prints LaTeX-ready table rows.
%
%  Scenario conventions (match the thesis):
%    - KDC, 1800 s, 23.9 km ; SOC0 = 60 % unless swept
%    - AC load follows ac_from_T_v3 (fit to the thesis scenario table)
%    - D_FC = k_ss * N_trans + k_ch * sum|dP_FC|   (Pei et al. 2008 form)
%    - H2 reported raw and SOC-corrected (SAE J2711 style)

mdl   = 'Kuwait_FCHEV_IEMS_v3';
load_system(mdl);
Tstop = 1800;  dist_km = 23.9;
K_SS = 1.96e-3;  K_CH = 5.93e-5;            % per transition ; per kW of |dP_FC|
E_BATT_KWH = 1.6;  ETA_FC = 0.55;  LHV = 33.3;
LIFE_CYCLES = 8371;

% ---- 48-run sweep grid: EDIT to match the thesis grid if different ----
SWEEP_T    = [15 20 25 30 35 40 45 50];      % 8 temperatures
SWEEP_SOC0 = [35 45 55 65 75 80];            % 6 initial SOC  -> 48 runs

R = struct();   % all results

%% ---------- Table 5.1 representative ----------
fprintf('\n=== Table 5.1 representative (IEMS) ===\n');
reps = {'European baseline',20; 'Kuwait mild summer',35; 'Kuwait extreme summer',45};
for k = 1:size(reps,1)
    r = run_case(mdl, Tstop, const_T(reps{k,2}), 60, 0, 0);
    R.rep(k) = r;  r.name = reps{k,1};
    print_row(r);
end

%% ---------- Table 5.3 comparative at 45 C ----------
fprintf('\n=== Table 5.3 comparative, 45 C ===\n');
R.cmp_naive = run_case(mdl, Tstop, const_T(45), 60, 0, 1); R.cmp_naive.name = 'No EMS (naive)';
R.cmp_mode1 = run_case(mdl, Tstop, const_T(25), 60, 0, 0); R.cmp_mode1.name = 'Mode 1 only (25 C)';
R.cmp_iems  = run_case(mdl, Tstop, const_T(45), 60, 0, 0); R.cmp_iems.name  = 'Full IEMS';
for r = [R.cmp_naive R.cmp_mode1 R.cmp_iems], print_row(r); end
fprintf('   (Mode-1-only run: mode histogram %s -- must be all Mode 1 to be valid)\n', mat2str(R.cmp_mode1.hist));

%% ---------- Table 5.4 seasonal ----------
fprintf('\n=== Table 5.4 seasonal ===\n');
seas = {'Winter',15; 'Spring/Fall',30; 'Summer',40; 'Extreme Summer',55};
for k = 1:size(seas,1)
    r = run_case(mdl, Tstop, const_T(seas{k,2}), 60, 0, 0); r.name = seas{k,1}; R.seas(k) = r; print_row(r);
end

%% ---------- Table 5.5 outside Kuwait ----------
fprintf('\n=== Table 5.5 outside-Kuwait ===\n');
outk = {'Alpine Winter',-3,8; 'Temperate Plains',15,0; 'Hilly Temperate',25,4; 'Hot Non-Gulf Desert',40,0};
for k = 1:size(outk,1)
    r = run_case(mdl, Tstop, const_T(outk{k,2}), 60, outk{k,3}, 0); r.name = outk{k,1}; R.outk(k) = r; print_row(r);
end

%% ---------- Anticipatory validation ----------
fprintf('\n=== Anticipatory layer ===\n');
Tp = timeseries([298.15; 313.15; 313.15], [0; 120; Tstop]);      % 25->40 C in 120 s (0.125 K/s)
R.ant_fast = run_case(mdl, Tstop, Tp, 60, 0, 0); R.ant_fast.name = 'Rapid warming 0.125 K/s';
Tp = timeseries([298.15; 306.15; 306.15], [0; 600; Tstop]);      % 25->33 C in 600 s (0.013 K/s)
R.ant_slow = run_case(mdl, Tstop, Tp, 60, 0, 0); R.ant_slow.name = 'Diurnal warming 0.013 K/s';
for r = [R.ant_fast R.ant_slow]
    fprintf('%-28s Mode5 share %.1f %%  H2 %.1f g\n', r.name, 100*r.hist(6)/sum(r.hist), r.H2_g);
end
% four-hour mixed: slow diurnal 28->42 C + two 10 K/120 s transients at 1 h and 3 h, KDC repeated
t4 = (0:1:14400)';
T4 = 301.15 + 14*(t4/14400);
for t0 = [3600 10800]
    seg = t4>=t0 & t4<t0+120;  T4(seg) = T4(seg) + 10*(t4(seg)-t0)/120;
    seg = t4>=t0+120 & t4<t0+900; T4(seg) = T4(seg) + 10*(1-(t4(seg)-t0-120)/780);
end
R.four_hour = run_case(mdl, 14400, timeseries(T4,t4), 60, 0, 0); R.four_hour.name = 'Four-hour mixed';
fprintf('%-28s Mode5 share %.1f %%  H2 %.1f g  modes %s\n', R.four_hour.name, ...
    100*R.four_hour.hist(6)/sum(R.four_hour.hist), R.four_hour.H2_g, mat2str(R.four_hour.hist));

%% ---------- 48-run sweep (Table 5.2, heatmap, D_FC) ----------
fprintf('\n=== 48-run sweep ===\n');
nT = numel(SWEEP_T); nS = numel(SWEEP_SOC0);
dom = zeros(nS,nT); act = zeros(6,1); Ntr = 0; dP = 0; H2s = zeros(nS,nT);
for i = 1:nS
    for j = 1:nT
        r = run_case(mdl, Tstop, const_T(SWEEP_T(j)), SWEEP_SOC0(i), 0, 0);
        [~,m] = max(r.hist); dom(i,j) = m-1;
        act = act + (r.hist(:) > 0);
        Ntr = Ntr + r.Ntrans;  dP = dP + r.sum_dP_kW;  H2s(i,j) = r.H2_g;
        R.sweep(i,j) = r;
        fprintf('  T=%2d SOC0=%2d : H2 %5.0f g  dom mode %d  trans %3d\n', SWEEP_T(j), SWEEP_SOC0(i), r.H2_g, dom(i,j), r.Ntrans);
    end
end
R.sweep_dom = dom; R.sweep_T = SWEEP_T; R.sweep_SOC0 = SWEEP_SOC0;
R.sweep_DFC = K_SS*Ntr + K_CH*dP;
fprintf('Runs activated of %d : M1 %d  M2 %d  M3 %d  M4 %d  M5 %d\n', nT*nS, act(2),act(3),act(4),act(5),act(6));
fprintf('Total transitions %d ; sum|dP_FC| %.0f kW ; D_FC = %.6f (start-stop %.6f, change %.6f)\n', ...
    Ntr, dP, R.sweep_DFC, K_SS*Ntr, K_CH*dP);
figure; imagesc(SWEEP_T, SWEEP_SOC0, dom); colorbar; xlabel('T_{amb} (C)'); ylabel('SOC_0 (%)'); title('Dominant mode'); set(gca,'YDir','normal');

%% ---------- Lifetime (Table 5.6) ----------
fprintf('\n=== Lifetime, %d cycles ===\n', LIFE_CYCLES);
for r = [R.cmp_naive R.cmp_mode1 R.cmp_iems]
    fprintf('%-22s %.1f kg H2 lifetime\n', r.name, r.H2c_g*LIFE_CYCLES/1000);
end

save('ch5_v3_results.mat','R');
fprintf('\nSaved ch5_v3_results.mat\n');

%% ======================= helpers =======================
function T = const_T(T_C)
    T = timeseries([T_C+273.15; T_C+273.15], [0; 1e6]);
end

function print_row(r)
    fprintf('%-24s T=%3d C  AC %.2f kW | SOC %.1f->%.1f (drop %+.2f pp) | H2 %.1f g (corr %.1f g, %.2f kg/100km) | D_FC %.6f (N=%d) | unserved %.3f MJ\n', ...
        r.name, r.T_C, r.AC_kW, r.SOC0, r.SOCend, r.SOCend-r.SOC0, r.H2_g, r.H2c_g, r.H2c_g/10/r.dist_km, r.D_FC, r.Ntrans, r.E_unserved_MJ);
end

function r = run_case(mdl, Tstop, T_profile, SOC0, grade_amp_pct, strategy_sel)
    % push scenario into base workspace (the model reads T_profile, grade_profile, strategy_sel)
    tg = (0:1:max(Tstop,1800))';
    grade_profile = timeseries(grade_amp_pct*sin(2*pi*tg/450), tg);
    assignin('base','T_profile',T_profile);
    assignin('base','grade_profile',grade_profile);
    assignin('base','strategy_sel',strategy_sel);
    set_param([mdl '/Battery_System/SOC_int'],'InitialCondition',num2str(SOC0));

    out = sim(mdl,'StopTime',num2str(Tstop));

    dt = 0.1; t = (0:dt:Tstop)';
    rs = @(n) rsamp(out.(n), t);
    Pfc = rs('FC_power_ts'); SOC = rs('SOC_ts'); if max(SOC) <= 1, SOC = SOC*100; end
    H2  = rs('H2_native_ts'); M = rs('Mode_ts'); Pu = rs('Punserved_ts'); AC = rs('AC_ts');
    Pd  = rs('PDemand_ts');

    r.T_C   = round(mean(T_profile.Data)-273.15);
    r.AC_kW = mean(AC);  r.SOC0 = SOC(1); r.SOCend = SOC(end);
    r.H2_g  = H2(end)*1000;
    E_fc = sum(Pfc)*dt;  dE = (SOC(end)-SOC(1))/100*1.6*3.6e6;
    r.H2c_g = (E_fc - dE)/(0.55*33.3*3.6e6)*1000;        % SOC-corrected (SAE J2711: subtract stored energy)
    r.Ntrans = sum(diff(M) ~= 0);
    r.sum_dP_kW = sum(abs(diff(Pfc)))/1000;
    r.D_FC = 1.96e-3*r.Ntrans + 5.93e-5*r.sum_dP_kW;
    r.hist = histcounts(M, -0.5:1:5.5);                   % modes 0..5
    r.E_unserved_MJ = sum(Pu)*dt/1e6;
    r.E_regen_MJ = sum(min(Pd,0))*dt/1e6;
    r.dist_km = 23.9 * Tstop/1800;
    r.name = '';
    r.SOC = SOC; r.M = M; r.t = t;                        % traces for figures
end

function y = rsamp(ts, t)
    if numel(ts.Time) == 1, y = ones(size(t))*double(ts.Data(1));
    else, y = interp1(ts.Time, double(squeeze(ts.Data)), t, 'previous', 'extrap'); end
end