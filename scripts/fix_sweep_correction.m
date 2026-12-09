%% fix_sweep_correction.m -- recompute every SOC-corrected hydrogen value from each run's own dSOC
%  The 48-run sweep in ch5_v3_results.mat carried a constant correction (-4.6 g on every run)
%  instead of one based on that run's SOC(end)-SOC(0). This recomputes H2c for ALL runs as
%       H2c = H2 - (SOCend - SOC0) [pp] * 0.87368 g/pp      (1.6 kWh pack, eta 0.55, LHV 33.3 kWh/kg)
%  which is identical to the SAE J2711 formula, then regenerates the figures and the table rows.
root = fullfile(fileparts(mfilename('fullpath')), '..', 'model'); cd(root);   % repository layout
load('ch5_v3_results.mat','R');
g_per_pp = 1.6*3.6e6/100 / (0.55*33.3*3.6e6) * 1000;          % = 0.87368 g per percentage point
fixr = @(r, soc0) setfield(r, 'H2c_g', r.H2_g - (r.SOCend - soc0)*g_per_pp);
for k = 1:numel(R.rep),  R.rep(k)  = fixr(R.rep(k),  R.rep(k).SOC0);  end
for k = 1:numel(R.seas), R.seas(k) = fixr(R.seas(k), R.seas(k).SOC0); end
for k = 1:numel(R.outk), R.outk(k) = fixr(R.outk(k), R.outk(k).SOC0); end
for f = {'cmp_naive','cmp_mode1','cmp_iems','ant_fast','ant_slow','four_hour'}
    R.(f{1}) = fixr(R.(f{1}), R.(f{1}).SOC0);
end
[nS, nT] = size(R.sweep); if nS ~= numel(R.sweep_SOC0), R.sweep = R.sweep'; [nS, nT] = size(R.sweep); end
for i = 1:nS, for j = 1:nT, R.sweep(i,j) = fixr(R.sweep(i,j), R.sweep_SOC0(i)); end, end
save('ch5_v3_results.mat','R');
fprintf('H2c recomputed for every run.\n');

make_ch5_figures_v3

H2m = reshape([R.sweep.H2c_g], size(R.sweep)); Nt = reshape([R.sweep.Ntrans], size(R.sweep)); dom = R.sweep_dom;
if size(dom,1) ~= nS, dom = dom'; end
fid = fopen('ch5_corrected_table_rows.txt','a');
fprintf(fid,'\n\n%% ===== AFTER fix_sweep_correction =====\n%% ---- Table A.2 sweep rows ----\n');
half = nS/2;
for i = 1:half, for j = 1:nT
    fprintf(fid,'%d & %d & %.0f & %d & %d & %d & %d & %.0f & %d & %d \\\\\n', R.sweep_T(j), R.sweep_SOC0(i), H2m(i,j), dom(i,j), Nt(i,j), ...
        R.sweep_T(j), R.sweep_SOC0(i+half), H2m(i+half,j), dom(i+half,j), Nt(i+half,j));
end, end
fprintf(fid,'H2 change 15->50 C at each SOC0: %s g\n', mat2str(round(H2m(:,end)-H2m(:,1))'));
fprintf(fid,'H2 change SOC0 35->80 at each T : %s g\n', mat2str(round(H2m(end,:)-H2m(1,:))));
fprintf(fid,'max-min across SOC0 at each T   : %s g\n', mat2str(round(max(H2m,[],1)-min(H2m,[],1))));
fprintf(fid,'Representative corrected: %s\n', mat2str(round([R.rep.H2c_g],1)));
fclose(fid); type ch5_corrected_table_rows.txt
