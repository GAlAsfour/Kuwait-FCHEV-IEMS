function [SOC_dot, P_batt, P_unserved, P_loss] = fcn(P_demand, AC_load, P_FC, Batt_ref, T_ambient, SOC)
E_BATT_KWH  = double(1.6);     % kWh  Nexo-class pack
P_AUX0      = double(300);     % W    12 V standby
P_REGEN_MAX = double(60000);   % W
ETA_REF     = double(0.95);
K_ETA_T     = double(0.003);   % per K above 308 K
SOC_MIN     = double(30);
SOC_MAX     = double(80);
E_J = E_BATT_KWH * double(3.6e6);
P_load = double(P_demand) + double(AC_load)*double(1000) + P_AUX0;
P_batt = P_load - double(P_FC);
P_dis_max = min(double(Batt_ref), double(80000));
P_unserved = double(0);
if P_batt > P_dis_max
    P_unserved = P_batt - P_dis_max;  P_batt = P_dis_max;
elseif P_batt < -P_REGEN_MAX
    P_batt = -P_REGEN_MAX;
end
if double(SOC) <= SOC_MIN && P_batt > 0
    P_unserved = P_unserved + P_batt;  P_batt = double(0);
elseif double(SOC) >= SOC_MAX && P_batt < 0
    P_batt = double(0);
end
eta = max(double(0.80), ETA_REF - K_ETA_T * max(double(0), double(T_ambient) - double(308)));
if P_batt > 0, P_chem = P_batt / eta; else, P_chem = P_batt * eta; end
P_loss  = abs(P_chem - P_batt);
SOC_dot = -double(100) * P_chem / E_J;
end
