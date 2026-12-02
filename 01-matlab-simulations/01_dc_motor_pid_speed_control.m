%% =====================================================================
%  PROJECT 01 : DC MOTOR SPEED CONTROL USING PID
% =====================================================================
%  Project idea:
%   A brushed DC motor (armature model: R, L, J, b, K) drives a load and we
%   want it to follow a speed set-point. The script simulates the motor's
%   electrical + mechanical dynamics and compares three controllers
%   (P, PI, PID). The PID uses a filtered derivative, voltage saturation
%   (24 V driver) and integrator anti-windup, exactly as you would code it
%   on a microcontroller. For each controller it computes rise time,
%   overshoot, settling time and steady-state error, then plots speed,
%   control voltage and armature current.
%
%  Model:
%     J*dw/dt = K*i - b*w
%     L*di/dt = V - R*i - K*w
%
%  Requirements: base MATLAB only (no toolboxes).
% =====================================================================
clear; clc; close all;

%% Motor parameters
J = 0.01;      % rotor inertia            [kg.m^2]
b = 0.1;       % viscous friction         [N.m.s]
K = 0.01;      % torque / back-EMF const  [N.m/A]
R = 1;         % armature resistance      [ohm]
L = 0.5;       % armature inductance      [H]
Vmax = 24;     % driver supply limit      [V]

motor = @(x, V) [(-b*x(1) + K*x(2))/J ;      % x(1) = speed  w  [rad/s]
                 (-K*x(1) - R*x(2) + V)/L];  % x(2) = current i [A]

%% Simulation settings
dt = 1e-4;  T = 4;  t = 0:dt:T;  N = numel(t);
wref = ones(1, N);           % 1 rad/s step at t = 0
wref(t >= 2) = 1.5;          % second step at t = 2 s
load_torque = zeros(1, N);
load_torque(t >= 3) = 0.005; % disturbance torque at t = 3 s

%% Controllers to compare   [Kp Ki Kd]
gains = [100   0   0 ;
         100 200   0 ;
         100 200  10 ];
names = {'P', 'PI', 'PID'};
tauD  = 0.01;                % derivative filter time constant [s]

W = zeros(3, N);  V = zeros(3, N);  I = zeros(3, N);

for g = 1:3
    Kp = gains(g,1);  Ki = gains(g,2);  Kd = gains(g,3);
    x = [0; 0];  integ = 0;  dfilt = 0;  yprev = 0;
    for k = 1:N
        y = x(1);
        e = wref(k) - y;
        % derivative on measurement (no derivative kick) + first-order filter
        dfilt = (tauD*dfilt - Kd*(y - yprev)) / (tauD + dt);
        yprev = y;
        u_raw = Kp*e + integ + dfilt;
        u = min(max(u_raw, -Vmax), Vmax);
        % anti-windup: integrate only when not pushing further into saturation
        if (u == u_raw) || (sign(e) ~= sign(u_raw))
            integ = integ + Ki*e*dt;
        end
        % RK4 integration of the motor model (+ load torque)
        f  = @(xx) motor(xx, u) - [load_torque(k)/J; 0];
        k1 = f(x); k2 = f(x + dt/2*k1); k3 = f(x + dt/2*k2); k4 = f(x + dt*k3);
        x  = x + dt/6*(k1 + 2*k2 + 2*k3 + k4);
        W(g,k) = x(1);  V(g,k) = u;  I(g,k) = x(2);
    end
end

%% Performance metrics on the first step (0 .. 2 s)
fprintf('%-5s %10s %12s %12s %12s\n', 'Ctrl', 'Rise[s]', 'Overshoot%', 'Settle[s]', 'SS error');
win = t < 2;
for g = 1:3
    m = step_metrics(t(win), W(g, win), 1);
    fprintf('%-5s %10.3f %12.2f %12.3f %12.4f\n', names{g}, m.rise, m.overshoot, m.settle, m.sserr);
end

%% Plots
figure('Name', 'DC motor speed control', 'Color', 'w', 'Position', [100 100 1000 700]);
cols = lines(3);
subplot(3,1,1); hold on; grid on;
plot(t, wref, 'k--', 'LineWidth', 1.2);
for g = 1:3, plot(t, W(g,:), 'Color', cols(g,:), 'LineWidth', 1.4); end
ylabel('\omega [rad/s]'); title('Speed response (step at 0 s and 2 s, load torque at 3 s)');
legend(['Reference', names], 'Location', 'southeast');
subplot(3,1,2); hold on; grid on;
for g = 1:3, plot(t, V(g,:), 'Color', cols(g,:), 'LineWidth', 1.2); end
yline(Vmax, 'r:'); ylabel('Voltage [V]'); title('Control effort (saturated at 24 V)');
subplot(3,1,3); hold on; grid on;
for g = 1:3, plot(t, I(g,:), 'Color', cols(g,:), 'LineWidth', 1.2); end
ylabel('Current [A]'); xlabel('Time [s]'); title('Armature current');

%% -------------------------------------------------------------------
function m = step_metrics(t, y, yfinal)
    % 10-90 % rise time, percent overshoot, 2 % settling time, SS error
    i10 = find(y >= 0.1*yfinal, 1);  i90 = find(y >= 0.9*yfinal, 1);
    if isempty(i10) || isempty(i90), m.rise = NaN; else, m.rise = t(i90) - t(i10); end
    m.overshoot = max(0, (max(y) - yfinal)/yfinal*100);
    outside = find(abs(y - yfinal) > 0.02*yfinal);
    if isempty(outside), m.settle = 0;
    elseif outside(end) == numel(t), m.settle = NaN;
    else, m.settle = t(outside(end) + 1);
    end
    m.sserr = abs(yfinal - mean(y(end-round(0.05*numel(y)):end)));
end
