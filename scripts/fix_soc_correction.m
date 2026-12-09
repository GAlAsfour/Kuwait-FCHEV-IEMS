%% fix_soc_correction.m -- corrects the sign of the SOC correction in the saved Chapter 5 results
%  Run from the model folder (IEMS_extracted). No re-simulation needed.
%
%  Bug: run_ch5_v3.m computed  H2c = (E_FC + dSOC*E_batt)/(eta*LHV), i.e. it ADDED the energy
%  stored in the battery. SAE J2711 charge-neutral correction SUBTRACTS it:
%       H2c = (E_FC - dSOC*E_batt)/(eta*LHV),   dSOC = SOC(end) - SOC(0)
%  Because H2 (native) = E_FC/(eta*LHV) exactly, the corrected value is  H2c_new = 2*H2 - H2c_old.
%
%  This script: (1) patches run_ch5_v3.m / Run_ch5_v3.m for future runs,
%               (2) fixes every H2c_g in ch5_v3_results.mat (keeps a backup),
%               (3) regenerates the Chapter 5 figures,
%               (4) writes ch5_corrected_table_rows.txt with the new rows for Tables 5.1-5.6 and A.2.

root = fullfile(fileparts(mfilename('fullpath')), '..', 'model');   % repository layout
cd(root);

% ---- (1) patch the script source for future runs ----
for fn = {'run_ch5_v3.m','Run_ch5_v3.m'}
    if exist(fn{1},'file')
        s = fileread(fn{1});
        s = strrep(s, 'r.H2c_g = (E_fc + dE)/(0.55*33.3*3.6e6)*1000;        % SOC-corrected', ...
                      'r.H2c_g = (E_fc - dE)/(0.55*33.3*3.6e6)*1000;        % SOC-corrected (SAE J2711: subtract stored energy)');
        fid = fopen(fn{1},'w'); fwrite(fid, s); fclose(fid);
    end
end

% ---- (2) fix the saved results ----
copyfile('ch5_v3_results.mat', 'ch5_v3_results_BEFORE_SIGNFIX.mat');
load('ch5_v3_results.mat','R');
fix = @(r) setfield(r, 'H2c_g', 2*r.H2_g - r.H2c_g);
for k = 1:numel(R.rep),  R.rep(k)  = fix(R.rep(k));  end
for k = 1:numel(R.seas), R.seas(k) = fix(R.seas(k)); end
for k = 1:numel(R.outk), R.outk(k) = fix(R.outk(k)); end
R.cmp_naive = fix(R.cmp_naive); R.cmp_mode1 = fix(R.cmp_mode1); R.cmp_iems = fix(R.cmp_iems);
R.ant_fast = fix(R.ant_fast); R.ant_slow = fix(R.ant_slow); R.four_hour = fix(R.four_hour);
for i = 1:numel(R.sweep), R.sweep(i) = fix(R.sweep(i)); end
save('ch5_v3_results.mat','R');
fprintf('H2c_g corrected in ch5_v3_results.mat (backup: ch5_v3_results_BEFORE_SIGNFIX.mat)\n');

% ---- (3) regenerate the figures (prints Tables 5.1-5.6 rows to the Command Window too) ----
make_ch5_figures_v3

% ---- (4) write the corrected table rows to a file ----
dist_km = 23.9; LIFE = 8371;
fid = fopen('ch5_corrected_table_rows.txt','w');
fprintf(fid,'%% ---- Table 5.1 representative (native g (SOC-corrected g) | kg/100 km corrected) ----\n');
for r = R.rep, fprintf(fid,'%s & %d\\textdegree C & %.2f~kW & %+.1f~pp & %.1f~g (%.1f) & %.2f \\\\\n', r.name, r.T_C, r.AC_kW, r.SOCend-r.SOC0, r.H2_g, r.H2c_g, r.H2c_g/10/dist_km); end
cmp = [R.cmp_naive R.cmp_mode1 R.cmp_iems];
fprintf(fid,'\n%% ---- Table 5.3 comparative ----\n');
for r = cmp, fprintf(fid,'%s & %.1f~g (%.1f) & %.2f & %.6f & %+.1f~pp \\\\\n', r.name, r.H2_g, r.H2c_g, r.H2c_g/10/dist_km, r.D_FC, r.SOCend-r.SOC0); end
fprintf(fid,'IEMS vs naive: simulated %.1f %%, SOC-corrected %.1f %%\n', 100*(1-R.cmp_iems.H2_g/R.cmp_naive.H2_g), 100*(1-R.cmp_iems.H2c_g/R.cmp_naive.H2c_g));
fprintf(fid,'\n%% ---- Table 5.4 seasonal ----\n');
for r = R.seas, fprintf(fid,'%s & %d\\textdegree C & %.2f~kW & %+.1f~pp & %.1f~g (%.1f) & %.2f \\\\\n', r.name, r.T_C, r.AC_kW, r.SOCend-r.SOC0, r.H2_g, r.H2c_g, r.H2c_g/10/dist_km); end
fprintf(fid,'\n%% ---- Table 5.5 outside Kuwait ----\n');
for r = R.outk, fprintf(fid,'%s & %d\\textdegree C & %+.1f~pp & %.1f~g (%.1f) & %.2f \\\\\n', r.name, r.T_C, r.SOCend-r.SOC0, r.H2_g, r.H2c_g, r.H2c_g/10/dist_km); end
fprintf(fid,'\n%% ---- Table 5.6 lifetime (200,000 km, %d cycles) ----\n', LIFE);
for r = cmp, L = r.H2c_g*LIFE/1000; fprintf(fid,'%s & %.1f kg & %.2f~t & %.2f~t & %.2f~t \\\\\n', r.name, L, L*11/1000, L*1.7/1000, L*24/1000); end
fprintf(fid,'\n%% ---- Table A.2 sweep rows (paste over the 24 rows in Appendix.tex) ----\n');
H2m = reshape([R.sweep.H2c_g], size(R.sweep)); Nt = reshape([R.sweep.Ntrans], size(R.sweep)); dom = R.sweep_dom;
nT = numel(R.sweep_T); nS = numel(R.sweep_SOC0);           % rows = SOC0, cols = T  (check: size(R.sweep))
if size(H2m,1) ~= nS, H2m = H2m'; Nt = Nt'; dom = dom'; end
half = nS/2;
for i = 1:half, for j = 1:nT
    fprintf(fid,'%d & %d & %.0f & %d & %d & %d & %d & %.0f & %d & %d \\\\\n', ...
        R.sweep_T(j), R.sweep_SOC0(i),      H2m(i,j),      dom(i,j),      Nt(i,j), ...
        R.sweep_T(j), R.sweep_SOC0(i+half), H2m(i+half,j), dom(i+half,j), Nt(i+half,j));
end, end
fprintf(fid,'\n%% ---- Fig 5.2(b) gradients (for the Section 5.2 text) ----\n');
fprintf(fid,'H2 change 15->50 C at each SOC0: %s g\n', mat2str(round(H2m(:,end)-H2m(:,1))'));
fprintf(fid,'H2 change SOC0 35->80 at each T : %s g\n', mat2str(round(H2m(end,:)-H2m(1,:))));
fclose(fid);
fprintf('\nCorrected table rows written to %s\n', fullfile(root,'ch5_corrected_table_rows.txt'));
type ch5_corrected_table_rows.txt
