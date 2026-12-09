function [FC_ref, Batt_ref, mode] = pil_step(SOC, P_demand, T_ambient, AC_load, dT_dt, reset)
persistent sp cyc n
if ischar(SOC)
    switch SOC
        case 'cycles', FC_ref = cyc(1:n); Batt_ref = []; mode = [];
        case 'close',  clear sp; FC_ref = []; Batt_ref = []; mode = [];
    end
    return
end
if isempty(sp)
    sp = serialport('/dev/cu.usbmodem1403', 115200, 'Timeout', 1); flush(sp);
    cyc = zeros(200000,1); n = 0;
end
if reset, n = 0; end
payload = [typecast(single([SOC P_demand T_ambient AC_load dT_dt]), 'uint8'), uint8(reset)];
c = uint8(0); for i = 1:numel(payload), c = bitxor(c, payload(i)); end
write(sp, [uint8([0xA5 0x5A]), payload, c], 'uint8');
r = uint8(read(sp, 19, 'uint8'));
if numel(r) < 19 || r(1) ~= 0xA5 || r(2) ~= 0x5A, error('pil_step: bad frame'); end
y = double(typecast(r(3:14), 'single'));
FC_ref = y(1); Batt_ref = y(2); mode = y(3);
n = n + 1; cyc(n) = double(typecast(r(15:18), 'uint32'));
end
