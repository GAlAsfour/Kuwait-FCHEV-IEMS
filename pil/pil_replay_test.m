%% pil_replay_test.m -- open-loop equivalence: MATLAB reference vs controller on the STM32
PORT = '/dev/cu.usbmodem1403';
F_CPU = 72e6;
mdl = 'Kuwait_FCHEV_IEMS_v3'; load_system(mdl);
tg = (0:0.1:1800)'; dt = 0.1;
rs = @(o,n) interp1(o.(n).Time, double(squeeze(o.(n).Data)), tg, 'previous','extrap');
% ---- scenario A: 45 C constant ----
T_profile = timeseries([318.15;318.15],[0;1e6]); grade_profile = timeseries(zeros(size(tg)),tg); strategy_sel = 0;
set_param([mdl '/Battery_System/SOC_int'],'InitialCondition','60');
out = sim(mdl,'StopTime','1800');
SOC = rs(out,'SOC_ts'); if max(SOC) > 1, SOC = SOC/100; end
U_A = [SOC, rs(out,'PDemand_ts'), 318.15*ones(size(tg)), 4.7143*ones(size(tg)), zeros(size(tg))];
% ---- scenario B: 25->38 C ramp ----
T_profile = timeseries([298.15;311.15;311.15],[0;104;1800]);
out = sim(mdl,'StopTime','1800');
SOC = rs(out,'SOC_ts'); if max(SOC) > 1, SOC = SOC/100; end
T   = interp1([0 104 1800],[298.15 311.15 311.15], tg);
dT  = lsim(tf(1,[2 1]), [0; diff(T)/dt], tg);
AC  = min(5.5, max(0.3, 5.5*(T-273.15-15)/35));
U_B = [SOC, rs(out,'PDemand_ts'), T, AC, dT];
Y_A = matlab_ref(U_A); Y_B = matlab_ref(U_B);
sp = serialport(PORT, 115200, 'Timeout', 1); flush(sp);
[Z_A, cyc_A] = board_run(sp, U_A);
[Z_B, cyc_B] = board_run(sp, U_B);
clear sp
for c = {{'45 C constant', Y_A, Z_A, cyc_A}, {'25->38 C ramp', Y_B, Z_B, cyc_B}}
    nm = c{1}{1}; Y = c{1}{2}; Z = c{1}{3}; cyc = c{1}{4};
    fprintf('\n--- %s (%d steps) ---\n', nm, size(Y,1));
    fprintf('FC_ref   max |err| %.3f W  (max rel %.2e)\n', max(abs(Y(:,1)-Z(:,1))), max(abs(Y(:,1)-Z(:,1))./max(Y(:,1),1)));
    fprintf('Batt_ref max |err| %.3f W\n', max(abs(Y(:,2)-Z(:,2))));
    fprintf('mode mismatches    %d of %d ; modes seen %s\n', sum(Y(:,3)~=Z(:,3)), size(Y,1), mat2str(unique(Z(:,3))'));
    fprintf('controller cycles  min %d  mean %.1f  max %d  ->  mean %.2f us, WCET %.2f us @ 72 MHz\n', min(cyc), mean(cyc), max(cyc), mean(cyc)/F_CPU*1e6, max(cyc)/F_CPU*1e6);
end
save('pil_replay_result.mat','U_A','Y_A','Z_A','cyc_A','U_B','Y_B','Z_B','cyc_B');
figure;
subplot(2,1,1); plot(tg, Y_B(:,1)/1e3, tg, Z_B(:,1)/1e3, '--'); legend('MATLAB','STM32'); ylabel('FC_{ref} (kW)'); title('25->38 C ramp'); grid on
subplot(2,1,2); plot(tg, Y_B(:,1)-Z_B(:,1)); ylabel('difference (W)'); xlabel('Time (s)'); grid on
function Y = matlab_ref(U)
    clear iems_logic_v3
    n = size(U,1); Y = zeros(n,3);
    for k = 1:n
        [fc, bt, m] = iems_logic_v3(U(k,1), U(k,2), U(k,3), U(k,4), U(k,5));
        Y(k,:) = [fc bt m];
    end
end
function [Z, cyc] = board_run(sp, U)
    n = size(U,1); Z = zeros(n,3); cyc = zeros(n,1);
    for k = 1:n
        payload = [typecast(single(U(k,:)), 'uint8'), uint8(k==1)];
        frame = [uint8([0xA5 0x5A]), payload, bitxor_all(payload)];
        write(sp, frame, 'uint8');
        r = read(sp, 19, 'uint8');
        if numel(r) < 19 || r(1) ~= 0xA5 || r(2) ~= 0x5A || bitxor_all(r(3:18)) ~= r(19)
            error('bad frame at step %d', k);
        end
        r = uint8(r);
        Z(k,:) = double(typecast(r(3:14), 'single'));
        cyc(k) = double(typecast(r(15:18), 'uint32'));
    end
end
function c = bitxor_all(v)
    c = uint8(0); for i = 1:numel(v), c = bitxor(c, uint8(v(i))); end
end
