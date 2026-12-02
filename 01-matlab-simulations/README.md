# MATLAB Mechatronics Projects

Ten self-contained MATLAB simulations of real mechatronics problems. Each project is one `.m` file. It starts with a header that explains the idea, followed by the complete code. All of them run on **base MATLAB (R2019b or newer)** and need no toolboxes.

**Author:** Ibrahim Mohamed Ibrahim Aly Noor

| # | Project | Key techniques |
|---|---------|----------------|
| 01 | DC motor speed control | PID, derivative filter, anti-windup, RK4, step metrics |
| 02 | Inverted pendulum on a cart | State space, controllability, LQR via Riccati, nonlinear ode45, animation |
| 03 | 2-DOF robot arm drawing a path | Inverse/forward kinematics, Jacobian, manipulability, animation |
| 04 | Differential-drive robot | Pure Pursuit path tracking, wheel-speed saturation |
| 05 | Ultrasonic + IMU sensor fusion | 3-state Kalman filter, bias estimation, outlier gating |
| 06 | Stepper motor CNC axis | Trapezoidal motion profile, step timing, Arduino timer table, torque check |
| 07 | Line-follower robot | IR sensor array model, PID steering, line-loss recovery |
| 08 | Water tank level control | Torricelli model, ON/OFF vs PI, energy and pump starts |
| 09 | AGV path planning | Occupancy grid, obstacle inflation, A* vs Dijkstra, path smoothing |
| 10 | Bearing fault detection | Defect frequencies, envelope analysis, Hilbert transform, diagnosis |

## How to run

Open any file in MATLAB and press **Run**. Each script prints its results in the Command Window and opens its own figures.
