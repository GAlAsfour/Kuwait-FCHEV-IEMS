function P_AC = fcn(T_K)
%% Cabin AC load vs ambient temperature, kW -- thesis Eq. 3.11, capped at 5.5 kW
T_C  = double(T_K) - double(273.15);
P_AC = min(double(5.5), max(double(0.3), double(5.5)*(T_C - double(15))/double(35)));
end
