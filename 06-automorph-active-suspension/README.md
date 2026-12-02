# AUToMORPH – Active Suspension for an RC Car

A 1/10-scale RC car whose suspension adjusts itself in real time to keep the body level on rough ground. Built by a team of 10 mechatronics students at New Mansoura University. **Certificate of Achievement – IEEE IC-SIT 2026.**

**My role:** assembly of the car and all of the code.

## How it works

1. **Sense** – an MPU6050 IMU reports acceleration over I²C; the ESP32 converts it to roll and pitch.
2. **Filter** – low-pass filter (α = 0.3) and a 3° deadband remove noise and servo jitter.
3. **Decide** – a PID controller turns the angle error into a servo correction (limited to ±500 µs).
4. **Act** – a PCA9685 drives MG995 servos that raise or lower each corner.
5. **Drive** – a PC script reads a gamepad and sends steering, throttle and the Passive/Active toggle over UART.

The loop runs every 10 ms (100 Hz). In simulation, active control cut body overshoot from 84 % to 6 %.

## Folder structure

```
01_Documents/          proposal, abstract, competition report, presentation, project summary
02_CAD/                SolidWorks parts & assembly, STEP / Parasolid exports
03_3D_Printing/        print-ready and assembly-positioned STL files
04_Electronics_PCB/    Altium project for the ESP32 control board
05_Simulation_MATLAB/  Simulink models: passive vs active suspension, road inputs
06_Images/             PCB renders and simulation results
07_Media/Videos/       competition video
```

## Tools

SolidWorks · Altium Designer · ESP32 (ESP-IDF / FreeRTOS, C) · Python · MATLAB / Simulink · PLA 3D printing
