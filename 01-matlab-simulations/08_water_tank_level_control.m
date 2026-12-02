%% =====================================================================
%  PROJECT 08 : WATER TANK LEVEL CONTROL (ON/OFF vs PI WITH VFD PUMP)
% =====================================================================
%  Project idea:
%   A cylindrical tank is filled by a pump and drains through an orifice
%   at the bottom (Torricelli's law - fluid mechanics). We need to hold
%   the water level at a set-point while the set-point changes and a
%   second drain valve is suddenly opened (disturbance).
%   Two real-world control strategies are compared:
%     1) ON/OFF control with hysteresis band (float switch + relay)
%     2) PI control of a variable-speed pump (VFD) with anti-windup,
%        designed by linearising the nonlinear tank model
%   The script reports level error, number of pump starts (relay wear)
%   and pumping energy for each strategy.
%
%   Model:  A dh/dt = Qin - Cd*a*sqrt(2*g*h) - Qdist
%  Requirements: base MATLAB only.
% =====================================================================
clear; clc; close all;

%% Plant
D_tank = 0.30;  A = pi*D_tank^2/4;     % tank cross-section [m^2]
d_out = 0.008;  a = pi*d_out^2/4;      % outlet orifice
Cd = 0.62;  g = 9.81;  Hmax = 0.8;
Qmax = 12/60000;                       % pump max 12 L/min [m^3/s]
P_pump = 120;                          % pump electrical power at full speed [W]

dt = 0.1;  T = 1800;  t = 0:dt:T;  N = numel(t);
href = 0.30*ones(1, N);  href(t >= 600) = 0.50;  href(t >= 1300) = 0.40;
open_valve = t >= 900;                 % second drain valve opens
a2 = pi*0.004^2/4;

%% PI design by linearisation at h0 = 0.4 m
h0 = 0.40;
tau = 2*A*h0/(Cd*a*sqrt(2*g*h0));      % time constant of linearised tank
Kplant = tau/A;                        % [m per m^3/s]
lambda = tau/4;                        % desired closed-loop time constant
Kp = tau/(Kplant*lambda);  Ti = tau;  Ki = Kp/Ti;
fprintf('Linearised tank: tau = %.0f s, gain = %.0f m/(m^3/s)\n', tau, Kplant);
fprintf('PI gains: Kp = %.3e, Ki = %.3e\n', Kp, Ki);

%% Simulate both strategies
names = {'ON/OFF (hysteresis \pm2 cm)', 'PI + VFD pump'};
H = zeros(2, N);  Q = zeros(2, N);  starts = [0 0];  energy = [0 0];
for c = 1:2
    h = 0.05;  pump_on = false;  integ = 0;
    for k = 1:N
        e = href(k) - h;
        if c == 1                                % relay with hysteresis
            if h < href(k) - 0.02 && ~pump_on, pump_on = true; starts(c) = starts(c) + 1; end
            if h > href(k) + 0.02, pump_on = false; end
            q = Qmax*pump_on;
        else                                     % PI with conditional integration
            u = Kp*e + integ;
            q = min(max(u, 0), Qmax);
            if q == u || sign(e) ~= sign(u - q), integ = integ + Ki*e*dt; end
            if q > 0.05*Qmax && (k == 1 || Q(c,k-1) <= 0.05*Qmax), starts(c) = starts(c) + 1; end
        end
        % RK2 integration of the nonlinear tank
        f = @(hh) (q - Cd*a*sqrt(2*g*max(hh,0)) - open_valve(k)*Cd*a2*sqrt(2*g*max(hh,0)))/A;
        h1 = h + dt/2*f(h);  h = min(max(h + dt*f(h1), 0), Hmax);
        H(c,k) = h;  Q(c,k) = q;
        energy(c) = energy(c) + P_pump*(q/Qmax)^3*dt*(c == 2) + P_pump*(q > 0)*dt*(c == 1);
    end
    iae = sum(abs(href - H(c,:)))*dt;
    fprintf('%-28s IAE = %6.1f m.s | pump starts = %4d | energy = %6.1f Wh\n', ...
            names{c}, iae, starts(c), energy(c)/3600);
end

%% Plots
figure('Name', 'Tank level control', 'Color', 'w', 'Position', [60 60 1100 650]);
subplot(2,1,1); hold on; grid on;
plot(t, href*100, 'k--', 'LineWidth', 1.3);
plot(t, H(1,:)*100, 'Color', [0.9 0.4 0.1]);
plot(t, H(2,:)*100, 'Color', [0.1 0.45 0.85], 'LineWidth', 1.5);
xline(900, ':', 'Drain valve opens');
ylabel('Level [cm]'); legend(['Set-point', names], 'Location', 'southeast');
title('Water level');
subplot(2,1,2); hold on; grid on;
plot(t, Q(1,:)*60000, 'Color', [0.9 0.4 0.1]);
plot(t, Q(2,:)*60000, 'Color', [0.1 0.45 0.85], 'LineWidth', 1.5);
ylabel('Pump flow [L/min]'); xlabel('Time [s]'); legend(names);
title('Pump command');
