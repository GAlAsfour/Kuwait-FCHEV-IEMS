# STM32 firmware (NUCLEO-F303RE)

STM32CubeIDE project for the processor-in-the-loop tests. The IEMS controller is the same logic as `model/iems_logic_v3.m`, in C with `float`. Each 0.1 s step the board receives one 23-byte frame over the ST-LINK virtual COM port (header A5 5A, five float32 inputs, reset flag, XOR checksum), runs the controller once with the DWT cycle counter around the call, and replies with FC_ref, Batt_ref, mode and the cycle count. See `pil/pil_step.m` for the MATLAB side of the protocol.

Build: `-O2` for the timing figures (3.4 µs worst case, 243 cycles at 72 MHz; 7.4 kB flash, 1.8 kB RAM); `-O0` for the execution-time histogram in the thesis (10.3 µs).
