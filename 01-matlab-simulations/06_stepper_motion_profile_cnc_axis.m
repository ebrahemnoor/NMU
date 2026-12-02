%% =====================================================================
%  PROJECT 06 : STEPPER MOTOR MOTION PROFILE FOR A CNC / 3D-PRINTER AXIS
% =====================================================================
%  Project idea:
%   A NEMA 17 stepper drives a carriage through a T8 lead screw
%   (lead 8 mm, 1/16 micro-stepping -> 400 steps/mm, see drawing MCT-08).
%   Real firmware (GRBL, Marlin) cannot just switch the motor to full speed:
%   it must follow an acceleration-limited TRAPEZOIDAL velocity profile,
%   otherwise the motor loses steps. This script:
%     1) Plans a trapezoidal (or triangular for short moves) profile for a
%        sequence of moves
%     2) Converts it into the exact time of every STEP pulse
%     3) Generates the timer reload values for an Arduino (ATmega328P,
%        16 MHz, Timer1 prescaler 8) and prints them as a C array
%     4) Checks the motor torque needed versus the motor's pull-out torque
%        curve, to verify that no steps will be lost
%
%  Requirements: base MATLAB only.
% =====================================================================
clear; clc; close all;

%% Axis / motor data
lead = 8e-3;                    % lead screw lead           [m/rev]
steps_rev = 200*16;             % full steps x microsteps
spm = steps_rev/lead;           % steps per metre
vmax = 0.05;  amax = 0.4;       % 50 mm/s, 400 mm/s^2
moves = [0.060, -0.020, 0.004, -0.044];  % relative moves [m]
mass = 1.5;  eta = 0.35;  mu = 0.1;      % carriage, screw efficiency, friction
J_rotor = 54e-7;  J_screw = 1.2e-6;      % [kg.m^2]
f_timer = 16e6/8;                         % Timer1 tick rate [Hz]

%% Plan all moves
t_all = []; p_all = []; v_all = []; a_all = []; step_t = []; p0 = 0; t0 = 0;
fprintf('%6s %10s %9s %9s %10s\n', 'Move', 'Dist[mm]', 'Vpeak', 'Time[s]', 'Profile');
for i = 1:numel(moves)
    D = abs(moves(i));  dir = sign(moves(i));
    ta = vmax/amax;  da = 0.5*amax*ta^2;
    if 2*da >= D                      % triangular profile
        ta = sqrt(D/amax); tc = 0; vp = amax*ta; kind = 'triangle';
    else                              % trapezoidal profile
        tc = (D - 2*da)/vmax; vp = vmax; kind = 'trapezoid';
    end
    Tm = 2*ta + tc;
    fprintf('%6d %10.1f %9.1f %9.3f %10s\n', i, moves(i)*1e3, vp*1e3, Tm, kind);

    tt = linspace(0, Tm, 400);
    [s, v, a] = profile(tt, ta, tc, vp, amax);
    t_all = [t_all, t0 + tt]; p_all = [p_all, p0 + dir*s];  %#ok<AGROW>
    v_all = [v_all, dir*v];   a_all = [a_all, dir*a];       %#ok<AGROW>

    % exact time of each step: invert s(t) = n/spm
    n = (1:round(D*spm)).';  sn = n/spm;
    tn = invert_profile(sn, ta, tc, vp, amax);
    step_t = [step_t; t0 + tn]; %#ok<AGROW>

    p0 = p0 + moves(i);  t0 = t0 + Tm + 0.2;   % 0.2 s dwell
end

%% Step frequency and timer values (first move)
n1 = round(abs(moves(1))*spm);
dts = diff([0; step_t(1:n1)]);
f_step = 1./dts;
ocr = round(dts*f_timer) - 1;
fprintf('\nMax step rate = %.0f steps/s (%.1f rev/s)\n', max(f_step), max(f_step)/steps_rev);
fprintf('Total STEP pulses for all moves = %d\n', numel(step_t));
fprintf('\n// Timer1 OCR1A values for the first 24 steps (16 MHz / 8)\n');
fprintf('const uint16_t accel_table[24] = {');
fprintf('%d, ', ocr(1:23)); fprintf('%d};\n', ocr(24));

%% Torque check
w_motor = 2*pi*abs(v_all)/lead;                       % rad/s
J_load = mass*(lead/(2*pi))^2/eta;
T_acc = (J_rotor + J_screw + J_load)*(2*pi*abs(a_all)/lead);
T_fric = mu*mass*9.81*lead/(2*pi*eta);
T_req = T_acc + T_fric;
rps = w_motor/(2*pi);
T_avail = 0.40 ./ (1 + (rps/12).^2);                  % approx. pull-out curve 0.4 N.m
margin = min(T_avail ./ T_req);
fprintf('\nPeak required torque = %.3f N.m, minimum safety factor = %.1f\n', max(T_req), margin);
if margin < 1.5, warning('Safety factor below 1.5 - reduce acceleration!'); end

%% Plots
figure('Name', 'Stepper motion profile', 'Color', 'w', 'Position', [60 60 1100 780]);
subplot(4,1,1); plot(t_all, p_all*1e3, 'LineWidth', 1.4); grid on; ylabel('Position [mm]');
title('Planned trapezoidal moves');
subplot(4,1,2); plot(t_all, v_all*1e3, 'LineWidth', 1.4); grid on; ylabel('Velocity [mm/s]');
subplot(4,1,3); plot(t_all, a_all*1e3, 'LineWidth', 1.4); grid on; ylabel('Accel [mm/s^2]');
subplot(4,1,4); plot(step_t(1:n1), f_step/1e3, '.', 'MarkerSize', 4); grid on;
ylabel('Step rate [kHz]'); xlabel('Time [s]'); title('Step pulse frequency (move 1)');

figure('Name', 'Torque check', 'Color', 'w');
plot(rps, T_req, '.', rps, T_avail, '.'); grid on;
xlabel('Motor speed [rev/s]'); ylabel('Torque [N.m]');
legend('Required', 'Available (pull-out)'); title('Motor torque margin');

%% -------------------------------------------------------------------
function [s, v, a] = profile(t, ta, tc, vp, am)
    s = zeros(size(t)); v = s; a = s;
    p1 = t < ta;  p2 = t >= ta & t < ta + tc;  p3 = t >= ta + tc;
    s(p1) = 0.5*am*t(p1).^2;           v(p1) = am*t(p1);  a(p1) = am;
    s1 = 0.5*am*ta^2;
    s(p2) = s1 + vp*(t(p2) - ta);      v(p2) = vp;        a(p2) = 0;
    td = t(p3) - ta - tc;  s2 = s1 + vp*tc;
    s(p3) = s2 + vp*td - 0.5*am*td.^2; v(p3) = vp - am*td; a(p3) = -am;
end

function tn = invert_profile(sn, ta, tc, vp, am)
    s1 = 0.5*am*ta^2;  s2 = s1 + vp*tc;
    tn = zeros(size(sn));
    p1 = sn <= s1;  p2 = sn > s1 & sn <= s2;  p3 = sn > s2;
    tn(p1) = sqrt(2*sn(p1)/am);
    tn(p2) = ta + (sn(p2) - s1)/vp;
    sr = sn(p3) - s2;                           % vp*td - am/2 td^2 = sr
    tn(p3) = ta + tc + (vp - sqrt(max(vp^2 - 2*am*sr, 0)))/am;
end
