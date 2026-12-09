% Kuwait FCHEV IEMS Startup Script
% Run this at start of every session
% [patched] cd('C:\Users\Eagle\Documents\MATLAB')
KDC = readtable('KDC_real.csv');
kuwait_dc_real = timeseries(KDC.Speed_kmh, KDC.Time_s);
kuwait_dc_real.Name = 'Real_Kuwait_KDC';
load('Kuwait_IEMS_FINAL.mat')
load('IEMS_ML_models.mat')
fprintf('Kuwait FCHEV workspace ready!\n')

