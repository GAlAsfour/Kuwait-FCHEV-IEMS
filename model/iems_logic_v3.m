function [FC_ref, Batt_ref, mode] = fcn(SOC, P_demand, T_ambient, AC_load, dT_dt)
%% Kuwait FCHEV IEMS Controller v3.1 -- charge-sustaining load-following base + mode offsets
FC_MIN=double(2000); FC_MAX=double(135000); BATT_MAX=double(80000);
TAU_BASE=double(5); DT_THRESH=double(0.05); SOC_TARGET=double(0.55);
K_SOC=double(100000); K_T=double(0.4);
DP_FCPRI=double(15000); DP_HOT=double(5000); DP_BATTPRI=double(15000); DP_ANTICIP=double(5000);
HYST=double(0.05);
persistent P_filt mode_prev
if isempty(P_filt),    P_filt=double(0);    end
if isempty(mode_prev), mode_prev=double(1); end
Ts=double(0.1);
P_filt = P_filt + (Ts/TAU_BASE)*(double(P_demand) - P_filt);
AC_W   = double(AC_load)*double(1000);
SOC_err= SOC_TARGET - double(SOC);
P_base = max(double(0), P_filt + AC_W + K_SOC*SOC_err);
soc_hi=double(0.70); if mode_prev==4, soc_hi=soc_hi-HYST; end
soc_lo=double(0.50); if mode_prev==2, soc_lo=soc_lo+HYST; end
dt_thr=DT_THRESH;    if mode_prev==5, dt_thr=double(0.6)*DT_THRESH; end
dt_thr=DT_THRESH;    if mode_prev==5, dt_thr=double(0.6)*DT_THRESH; end
FC_ref=P_base; Batt_ref=double(60000); mode=double(1);
if double(dT_dt)>dt_thr && double(T_ambient)<double(313)
    anticip_frac=min(double(1), double(dT_dt)/(DT_THRESH*double(3)));
    FC_ref=P_base+anticip_frac*DP_ANTICIP; Batt_ref=double(50000); mode=double(5);
elseif double(SOC)>soc_hi
    FC_ref=P_base-DP_BATTPRI; Batt_ref=double(80000); mode=double(4);
elseif double(T_ambient)>double(313) && double(AC_load)>double(2)
    hot_frac=max(double(0),min(double(1),(SOC_TARGET+double(0.10)-double(SOC))/double(0.10)));
    FC_ref=P_base+hot_frac*DP_HOT; Batt_ref=double(60000); mode=double(3);
elseif double(SOC)<soc_lo
    FC_ref=P_base+DP_FCPRI; Batt_ref=double(40000); mode=double(2);
else
    T_fac=double(1)+K_T*max(double(0),(double(T_ambient)-double(308))/double(15));
    FC_ref=P_base*T_fac; Batt_ref=double(60000); mode=double(1);
end
mode_prev=mode;
FC_lo=FC_MIN; if mode==4, FC_lo=double(0); end   % Mode 4 = stack idle-stop allowed
FC_ref=max(FC_lo,min(FC_MAX,FC_ref));
Batt_ref=max(double(0),min(BATT_MAX,Batt_ref));
end
