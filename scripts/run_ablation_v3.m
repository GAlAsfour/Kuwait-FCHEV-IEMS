%% run_ablation_v3.m -- isolates what each climate feature of the IEMS contributes (examiner comment 2)
%  Builds temporary model variants by editing the IEMS_Logic chart script, runs the 45 C
%  Kuwait extreme-summer scenario (and the 25->38 C ramp for Mode 5) and prints a LaTeX table.
%  Run from the model folder after kuwait_startup_local. Takes ~6 simulations (~8 min).
% run from the repository's model/ folder (see README)
src = 'Kuwait_FCHEV_IEMS_v3';
load_system(src);
lg0 = find(sfroot,'-isa','Stateflow.EMChart','Path',[src '/IEMS_Controller/IEMS_Logic']);
base_script = lg0.Script;

variants = {
 'Full IEMS',                         {}
 'IEMS without Mode 3 (reactive off)', {'elseif double(T_ambient)>double(313) && double(AC_load)>double(2)', 'elseif false'}
 'IEMS without Modes 3 and 5, T_fac=1 (no climate features)', ...
     {'elseif double(T_ambient)>double(313) && double(AC_load)>double(2)', 'elseif false'; ...
      'if double(dT_dt)>dt_thr && double(T_ambient)<double(313)', 'if false'; ...
      'K_T=double(0.4)', 'K_T=double(0)'}
};

tg = (0:0.1:1800)'; dt = 0.1; dist_km = 23.9;
rs = @(o,n) interp1(o.(n).Time, double(squeeze(o.(n).Data)), tg, 'previous','extrap');
grade_profile = timeseries(zeros(size(tg)),tg);

function r = run_and_measure(mdl, tg, dt, rs)
    out = sim(mdl,'StopTime','1800');
    Pfc = rs(out,'FC_power_ts'); SOC = rs(out,'SOC_ts'); if max(SOC)<=1, SOC = SOC*100; end
    M = rs(out,'Mode_ts');
    r.H2_g  = out.H2_native_ts.Data(end)*1000;
    E_fc = sum(Pfc)*dt; dE = (SOC(end)-SOC(1))/100*1.6*3.6e6;
    r.H2c_g = (E_fc - dE)/(0.55*33.3*3.6e6)*1000;          % SAE J2711 sign: subtract stored energy
    r.dSOC = SOC(end)-SOC(1);
    r.Ntrans = sum(diff(M)~=0); r.sum_dP_kW = sum(abs(diff(Pfc)))/1000;
    r.D_FC = 1.96e-3*r.Ntrans + 5.93e-5*r.sum_dP_kW;
    r.hist = histcounts(M, -0.5:1:5.5);
end

res = struct('name',{},'H2_g',{},'H2c_g',{},'dSOC',{},'Ntrans',{},'sum_dP_kW',{},'D_FC',{},'hist',{});
% ---- 45 C, SOC0 = 60 %, IEMS variants ----
T_profile = timeseries([318.15;318.15],[0;1e6]); strategy_sel = 0;
for v = 1:size(variants,1)
    mdl = sprintf('%s_abl%d', src, v);
    if exist([mdl '.slx'],'file'), delete([mdl '.slx']); end
    load_system(src); save_system(src, mdl); load_system(mdl);
    lg = find(sfroot,'-isa','Stateflow.EMChart','Path',[mdl '/IEMS_Controller/IEMS_Logic']);
    s = base_script; ed = variants{v,2};
    for k = 1:size(ed,1)
        assert(contains(s, ed{k,1}), 'pattern not found in chart script: %s', ed{k,1});
        s = strrep(s, ed{k,1}, ed{k,2});
    end
    lg.Script = s; set_param([mdl '/Battery_System/SOC_int'],'InitialCondition','60'); save_system(mdl);
    r = run_and_measure(mdl, tg, dt, rs); r.name = variants{v,1}; res(end+1) = r; %#ok<SAGROW>
    fprintf('%-60s H2 %.1f g (corr %.1f)  dSOC %+.1f pp  D_FC %.4f  modes %s\n', r.name, r.H2_g, r.H2c_g, r.dSOC, r.D_FC, mat2str(r.hist(2:6)));
    close_system(mdl, 0);
end
% ---- naive baseline, same condition ----
load_system(src); set_param([src '/Battery_System/SOC_int'],'InitialCondition','60'); strategy_sel = 1;
r = run_and_measure(src, tg, dt, rs); r.name = 'Naive power-following (no EMS)'; res(end+1) = r;
fprintf('%-60s H2 %.1f g (corr %.1f)  dSOC %+.1f pp  D_FC %.4f\n', r.name, r.H2_g, r.H2c_g, r.dSOC, r.D_FC);
strategy_sel = 0;

% ---- Mode 5 on/off on the 25->38 C ramp (104 s), SOC0 = 60 % ----
T_profile = timeseries([298.15;311.15;311.15],[0;104;1800]);
load_system(src); r5on = run_and_measure(src, tg, dt, rs);
mdl = [src '_abl5']; if exist([mdl '.slx'],'file'), delete([mdl '.slx']); end
load_system(src); save_system(src, mdl); load_system(mdl);
lg = find(sfroot,'-isa','Stateflow.EMChart','Path',[mdl '/IEMS_Controller/IEMS_Logic']);
s = strrep(base_script, 'if double(dT_dt)>dt_thr && double(T_ambient)<double(313)', 'if false'); assert(~strcmp(s,base_script));
lg.Script = s; set_param([mdl '/Battery_System/SOC_int'],'InitialCondition','60'); save_system(mdl);
r5off = run_and_measure(mdl, tg, dt, rs); close_system(mdl,0);

% ---- LaTeX rows ----
fid = fopen('ablation_rows.txt','w');
fprintf(fid,'%% Table: ablation at 45 C, SOC0 = 60 %% -- Configuration & H2 sim (corr) & D_FC & dSOC\n');
for r = res, fprintf(fid,'%s & %.1f~g (%.1f) & %.4f & %+.1f~pp \\\\\n', r.name, r.H2_g, r.H2c_g, r.D_FC, r.dSOC); end
fprintf(fid,'\n%% Mode 5 on the 25->38 C ramp: with Mode 5 H2 %.1f g (corr %.1f), D_FC %.4f, Mode-5 share %.1f %% | without Mode 5 H2 %.1f g (corr %.1f), D_FC %.4f\n', ...
    r5on.H2_g, r5on.H2c_g, r5on.D_FC, 100*r5on.hist(6)/sum(r5on.hist), r5off.H2_g, r5off.H2c_g, r5off.D_FC);
fclose(fid); type ablation_rows.txt
save('ablation_results.mat','res','r5on','r5off');
