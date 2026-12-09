%% make_ch5_figures_v3.m -- regenerate the Chapter 5 figures and print the LaTeX table rows
load('ch5_v3_results.mat','R');
outdir = 'Figures_v3'; if ~exist(outdir,'dir'), mkdir(outdir); end
set(groot,'defaultAxesFontSize',11,'defaultLineLineWidth',1.3);
LIFE = 8371; CI = [11 1.7 24];
dist_km = 23.9;
repn  = {'European baseline (20 °C)','Kuwait mild summer (35 °C)','Kuwait extreme summer (45 °C)'};
for k = 1:3, R.rep(k).name = repn{k}; end
seasn = {'Winter','Spring/Fall','Summer','Extreme Summer'};        for k = 1:4, R.seas(k).name = seasn{k}; end
outkn = {'Alpine Winter','Temperate Plains','Hilly Temperate','Hot Non-Gulf Desert'}; for k = 1:4, R.outk(k).name = outkn{k}; end
R.cmp_naive.name = 'No EMS (naive)'; R.cmp_mode1.name = 'Mode 1 only (25 °C)'; R.cmp_iems.name = 'Full IEMS';
col = [0 0.447 0.741; 0.850 0.325 0.098; 0.929 0.694 0.125];
modecol = [0.20 0.30 0.75; 0.85 0.33 0.10; 0.93 0.69 0.13; 0.47 0.67 0.19; 0.49 0.18 0.56];
modename = {'1 Normal','2 FC priority','3 Kuwait-hot','4 Batt. priority','5 Anticipatory'};
%% Fig_SOCTrajectories
f = figure('Position',[100 100 900 760]);
subplot(4,1,1); hold on; grid on
for k = 1:3, plot(R.rep(k).t, R.rep(k).SOC, 'Color', col(k,:)); end
ylabel('SOC (%)'); legend(repn,'Location','southwest'); xlim([0 1800]); title('State of charge')
for k = 1:3
    subplot(4,1,k+1);
    Mv = R.rep(k).M; tv = R.rep(k).t; idx = [1; find(diff(Mv)~=0)+1; numel(Mv)+1]; hold on
    for s = 1:numel(idx)-1, a = idx(s); b = idx(s+1)-1; m = Mv(a); patch([tv(a) tv(b) tv(b) tv(a)], [m-0.4 m-0.4 m+0.4 m+0.4], modecol(m,:), 'FaceAlpha', 0.8, 'EdgeColor', 'none'); end
    grid on
    ylim([0.5 5.5]); yticks(1:5); yticklabels(modename); xlim([0 1800]); title(repn{k},'FontWeight','normal')
end
xlabel('Time (s)');
exportgraphics(f, fullfile(outdir,'Fig_SOCTrajectories.png'), 'Resolution',200);
%% Fig_ModeActivationHeatmap: (a) dominant mode, (b) SOC-corrected H2
modecol = [0.20 0.30 0.75; 0.85 0.33 0.10; 0.93 0.69 0.13; 0.47 0.67 0.19; 0.49 0.18 0.56];
H2m = reshape([R.sweep.H2c_g], size(R.sweep));
f = figure('Position',[100 100 1250 480]);
ax = subplot(1,2,1);
imagesc(R.sweep_T, R.sweep_SOC0, R.sweep_dom); set(gca,'YDir','normal');
colormap(ax, modecol); clim(ax,[0.5 5.5]); cb = colorbar; cb.Ticks = 1:5; cb.TickLabels = modename;
hold on
for i = 1:numel(R.sweep_SOC0), for j = 1:numel(R.sweep_T), h = R.sweep(i,j).hist;
    if h(3) > 0, plot(R.sweep_T(j)-1, R.sweep_SOC0(i), 'o', 'MarkerSize', 9, 'MarkerFaceColor', modecol(2,:), 'MarkerEdgeColor', 'k'); end
    if h(5) > 0, plot(R.sweep_T(j)+1, R.sweep_SOC0(i), '^', 'MarkerSize', 9, 'MarkerFaceColor', modecol(4,:), 'MarkerEdgeColor', 'k'); end
end, end
xlabel('Ambient temperature (°C)'); ylabel('Initial state of charge (%)');
title({'(a) Dominant supervisory mode', [char(9679) ' Mode 2 activated     ' char(9650) ' Mode 4 activated']}, 'FontWeight', 'normal');
ax = subplot(1,2,2);
imagesc(R.sweep_T, R.sweep_SOC0, H2m); set(gca,'YDir','normal'); colormap(ax, parula);
cb = colorbar; cb.Label.String = 'H_2 per cycle, SOC-corrected (g)';
for i = 1:numel(R.sweep_SOC0), for j = 1:numel(R.sweep_T)
    text(R.sweep_T(j), R.sweep_SOC0(i), sprintf('%.0f', H2m(i,j)), 'HorizontalAlignment','center', 'FontSize', 9, 'Color', 'w');
end, end
xlabel('Ambient temperature (°C)'); ylabel('Initial state of charge (%)'); title('(b) Hydrogen consumption');
exportgraphics(f, fullfile(outdir,'Fig_ModeActivationHeatmap.png'), 'Resolution',200);
%% Fig_AnticipatoryValidation
cases = {R.ant_fast, [298.15 311.15 311.15], [0 104 1800], 'Rapid warming, 0.125 K/s'; ...
         R.ant_slow, [298.15 306.15 306.15], [0 600 1800], 'Diurnal warming, 0.013 K/s'};
f = figure('Position',[100 100 1000 700]);
for c = 1:2
    r = cases{c,1}; t = r.t;
    T  = interp1(cases{c,3}, cases{c,2}, t, 'linear');
    dT = [0; diff(T)./diff(t)];
    dTf = lsim(tf(1,[2 1]), dT, t);
    subplot(3,2,c);   plot(t, T-273.15); grid on; ylabel('T_{amb} (°C)'); title(cases{c,4}); xlim([0 1800])
    subplot(3,2,c+2); plot(t, dTf); hold on; yline(0.05,'--','enter'); yline(0.03,':','exit'); grid on
    ylabel('dT/dt filtered (K/s)'); xlim([0 1800]); ylim([-0.01 0.15])
    subplot(3,2,c+4); Mv = r.M; idx = [1; find(diff(Mv)~=0)+1; numel(Mv)+1]; hold on
    for s = 1:numel(idx)-1, a = idx(s); b = idx(s+1)-1; m = Mv(a); patch([t(a) t(b) t(b) t(a)], [m-0.4 m-0.4 m+0.4 m+0.4], modecol(m,:), 'FaceAlpha', 0.8, 'EdgeColor', 'none'); end
    grid on
    ylabel('Mode'); xlabel('Time (s)'); ylim([0.5 5.5]); yticks(1:5); yticklabels(modename); xlim([0 1800])
end
exportgraphics(f, fullfile(outdir,'Fig_AnticipatoryValidation.png'), 'Resolution',200);
%% Fig_ComparativeBarChart
cmp = [R.cmp_naive R.cmp_mode1 R.cmp_iems];
f = figure('Position',[100 100 760 460]);
bar(categorical({cmp.name}, {cmp.name}), [[cmp.H2_g]' [cmp.H2c_g]']);
legend({'H_2 as simulated','H_2 SOC-corrected'},'Location','northoutside','Orientation','horizontal'); grid on; ylim([0 360])
ylabel('Hydrogen per 23.9 km cycle (g)');
for k = 1:3, text(k, cmp(k).H2c_g+8, sprintf('%.2f kg/100 km', cmp(k).H2c_g/10/dist_km), 'HorizontalAlignment','center'); end
exportgraphics(f, fullfile(outdir,'Fig_ComparativeBarChart.png'), 'Resolution',200);
%% Fig_LifecycleCO2BarChart
life_kg = [cmp.H2c_g]*LIFE/1000;
co2_t   = life_kg' * CI / 1000;
f = figure('Position',[100 100 760 460]);
bar(categorical({cmp.name},{cmp.name}), co2_t); grid on
legend({'Grey H_2 (11 kg/kg)','Green H_2 (1.7 kg/kg)','Grid-average (24 kg/kg)'},'Location','northoutside','Orientation','horizontal');
ylabel('Lifetime CO_2e (t), 200,000 km');
exportgraphics(f, fullfile(outdir,'Fig_LifecycleCO2BarChart.png'), 'Resolution',200);
%% LaTeX rows
fprintf('\n%% ---- Table 5.1 representative ----\n');
for r = R.rep, fprintf('%s & %d\\textdegree C & %.2f~kW & %+.1f~pp & %.1f~g (%.1f) & %.2f \\\\\n', r.name, r.T_C, r.AC_kW, r.SOCend-r.SOC0, r.H2_g, r.H2c_g, r.H2c_g/10/dist_km); end
fprintf('\n%% ---- Table 5.2 mode activation (runs of 48) ----\n');
act = zeros(1,6); for i=1:numel(R.sweep), act = act + (R.sweep(i).hist>0); end
fprintf('Mode 1 & %d \\\\ Mode 2 & %d \\\\ Mode 3 & %d \\\\ Mode 4 & %d \\\\ Mode 5 & %d \\\\\n', act(2),act(3),act(4),act(5),act(6));
Ntr = sum([R.sweep.Ntrans]); dP = sum([R.sweep.sum_dP_kW]);
fprintf('Sweep: %d transitions, D_FC = %.6f (start-stop %.6f, change %.6f); mean per run %.6f\n', Ntr, R.sweep_DFC, 1.96e-3*Ntr, 5.93e-5*dP, R.sweep_DFC/numel(R.sweep));
fprintf('\n%% ---- Table 5.3 comparative ----\n');
for r = cmp, fprintf('%s & %.1f~g (%.1f) & %.2f & %.6f & %+.1f~pp \\\\\n', r.name, r.H2_g, r.H2c_g, r.H2c_g/10/dist_km, r.D_FC, r.SOCend-r.SOC0); end
fprintf('\n%% ---- Table 5.4 seasonal ----\n');
for r = R.seas, fprintf('%s & %d\\textdegree C & %.2f~kW & %+.1f~pp & %.1f~g (%.1f) & %.2f \\\\\n', r.name, r.T_C, r.AC_kW, r.SOCend-r.SOC0, r.H2_g, r.H2c_g, r.H2c_g/10/dist_km); end
fprintf('\n%% ---- Table 5.5 outside Kuwait ----\n');
gr = {'$\\pm8\\%%$','0\\%% (flat)','$\\pm4\\%%$','0\\%% (flat)'};
for k = 1:4, r = R.outk(k); fprintf(['%s & $%d$\\textdegree C & ' gr{k} ' & %+.1f~pp & %.1f~g (%.1f) & %.2f \\\\\n'], r.name, r.T_C, r.SOCend-r.SOC0, r.H2_g, r.H2c_g, r.H2c_g/10/dist_km); end
fprintf('\n%% ---- Table 5.6 lifetime ----\n');
for k = 1:3, fprintf('%s & %.1f kg & %.2f~t & %.2f~t & %.2f~t \\\\\n', cmp(k).name, life_kg(k), co2_t(k,1), co2_t(k,2), co2_t(k,3)); end
fprintf('\n%% ---- anticipatory ----\n');
fprintf('fast %.1f %% | slow %.1f %% | four-hour %.1f %%, %d transitions\n', 100*R.ant_fast.hist(6)/sum(R.ant_fast.hist), 100*R.ant_slow.hist(6)/sum(R.ant_slow.hist), 100*R.four_hour.hist(6)/sum(R.four_hour.hist), R.four_hour.Ntrans);
fprintf('\nFigures written to %s\n', outdir);
