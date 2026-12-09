function [FC_ref, Batt_ref, mode] = fcn(P_demand, AC_load)
%% Naive power-following baseline: FC follows load, battery only buffers transients.
FC_ref   = max(double(5000), min(double(135000), max(double(0), double(P_demand)) + double(1000)*double(AC_load)));
Batt_ref = double(80000);
mode     = double(0);
end
