%% pil_closed_loop.m -- closed-loop PIL: plant in Simulink, controller on the STM32
src = 'Kuwait_FCHEV_IEMS_v3'; pil = 'Kuwait_FCHEV_IEMS_v3_PIL';
if ~exist([pil '.slx'],'file')
    load_system(src); save_system(src, pil); close_system(pil);
end
load_system(pil);
lg = find(sfroot,'-isa','Stateflow.EMChart','Path',[pil '/IEMS_Controller/IEMS_Logic']);
lg.Script = sprintf(['function [FC_ref, Batt_ref, mode] = fcn(SOC, P_demand, T_ambient, AC_load, dT_dt)\n' ...
    'coder.extrinsic(''pil_step'');\n' ...
    'persistent first\n' ...
    'if isempty(first), first = true; end\n' ...
    'FC_ref = 0; Batt_ref = 0; mode = 0;\n' ...
    '[FC_ref, Batt_ref, mode] = pil_step(double(SOC), double(P_demand), double(T_ambient), double(AC_load), double(dT_dt), double(first));\n' ...
    'first = false;\n' ...
    'end\n']);
set_param(pil, 'SimulationMode', 'normal');
save_system(pil);
tg = (0:0.1:1800)'; dt = 0.1;
T_profile = timeseries([318.15;318.15],[0;1e6]); grade_profile = timeseries(zeros(size(tg)),tg); strategy_sel = 0;
for m = {src, pil}
    load_system(m{1}); set_param([m{1} '/Battery_System/SOC_int'],'InitialCondition','60');
end
rs = @(o,n) interp1(o.(n).Time, double(squeeze(o.(n).Data)), tg, 'previous','extrap');
fprintf('Pure simulation ...\n'); tic; out_sim = sim(src,'StopTime','1800'); t_sim = toc;
fprintf('PIL (board in the loop) ...\n'); tic; out_pil = sim(pil,'StopTime','1800'); t_pil = toc;
cyc = pil_step('cycles'); pil_step('close');
H2s = out_sim.H2_native_ts.Data(end)*1000; H2p = out_pil.H2_native_ts.Data(end)*1000;
SOCs = rs(out_sim,'SOC_ts'); SOCp = rs(out_pil,'SOC_ts'); if max(SOCs)<=1, SOCs=SOCs*100; SOCp=SOCp*100; end
Ms = rs(out_sim,'Mode_ts'); Mp = rs(out_pil,'Mode_ts');
FCs = rs(out_sim,'FC_power_ts'); FCp = rs(out_pil,'FC_power_ts');
fprintf('\n--- closed-loop PIL vs simulation, 45 C ---\n');
fprintf('H2            : sim %.2f g  |  PIL %.2f g  |  diff %.3f g (%.3f %%)\n', H2s, H2p, H2p-H2s, 100*(H2p-H2s)/H2s);
fprintf('SOC end       : sim %.3f %%  |  PIL %.3f %%  |  max |dSOC| over run %.4f pp\n', SOCs(end), SOCp(end), max(abs(SOCs-SOCp)));
fprintf('P_FC          : max |diff| %.2f W, RMS %.2f W\n', max(abs(FCs-FCp)), rms(FCs-FCp));
fprintf('mode          : %d mismatched steps of %d\n', sum(Ms~=Mp), numel(Ms));
fprintf('controller    : %d steps on target; cycles min %d mean %.1f max %d -> WCET %.2f us @ 72 MHz\n', numel(cyc), min(cyc), mean(cyc), max(cyc), max(cyc)/72e6*1e6);
fprintf('wall time     : sim %.1f s, PIL %.1f s (%.1f ms per controller step incl. serial)\n', t_sim, t_pil, 1000*t_pil/numel(cyc));
save('pil_closed_loop_result.mat','out_sim','out_pil','cyc','t_sim','t_pil');
figure;
subplot(3,1,1); plot(tg, FCs/1e3, tg, FCp/1e3, '--'); legend('simulation','PIL'); ylabel('P_{FC} (kW)'); grid on; title('Closed-loop PIL vs simulation, 45 °C')
subplot(3,1,2); plot(tg, SOCs, tg, SOCp, '--'); ylabel('SOC (%)'); grid on
subplot(3,1,3); plot(tg, FCs-FCp); ylabel('P_{FC} diff (W)'); xlabel('Time (s)'); grid on
