%% =====================================================================
%  PROJECT 05 : SENSOR FUSION WITH A KALMAN FILTER (ULTRASONIC + IMU)
% =====================================================================
%  Project idea:
%   A robot carriage moves on a rail. We have two cheap sensors:
%     - HC-SR04 ultrasonic distance sensor : 20 Hz, noisy (sigma = 2 cm),
%       occasional spikes (bad echoes)
%     - MPU-6050 accelerometer             : 100 Hz, noisy AND biased
%   Neither sensor alone is good enough: the ultrasonic is noisy and slow,
%   and integrating the accelerometer drifts away within seconds.
%   A 3-state Kalman filter [position; velocity; accel bias] fuses both:
%   the accelerometer drives the prediction step and the ultrasonic
%   corrects it. The filter also estimates the accelerometer bias online
%   and rejects outlier echoes with an innovation (chi-square) gate.
%   Results: RMSE comparison, 3-sigma bounds, bias convergence.
%
%  Requirements: base MATLAB only.
% =====================================================================
clear; clc; close all;
rng(7);

%% Ground truth motion
dt = 0.01;  T = 30;  t = (0:dt:T).';  N = numel(t);
a_true = 0.4*sin(0.6*t) + 0.25*sin(1.7*t + 1) .* (t > 10);
v_true = cumtrapz(t, a_true);
p_true = 1.0 + cumtrapz(t, v_true);

%% Sensors
sig_a = 0.05;  bias_a = 0.12;                    % accelerometer [m/s^2]
a_meas = a_true + bias_a + sig_a*randn(N, 1);
sig_u = 0.02;  us_every = 5;                     % ultrasonic 20 Hz
z_us = nan(N, 1);
z_us(1:us_every:end) = p_true(1:us_every:end) + sig_u*randn(numel(1:us_every:N), 1);
spikes = find(~isnan(z_us));  spikes = spikes(randperm(numel(spikes), 12));
z_us(spikes) = z_us(spikes) + 0.4*(2*rand(12,1) - 1);   % bad echoes

%% Kalman filter
F = [1 dt -dt^2/2; 0 1 -dt; 0 0 1];
Bu = [dt^2/2; dt; 0];
G = [dt^2/2; dt; 0];
Q = G*G'*sig_a^2 + diag([0 0 (2e-4)^2]);      % bias random walk
H = [1 0 0];  R = sig_u^2;
gate = 9;                                       % chi-square 1 dof, ~99.7 %

x = [z_us(1); 0; 0];  P = diag([sig_u^2, 0.5, 0.2^2]);
Xk = zeros(N, 3);  Sd = zeros(N, 3);  rejected = 0;
for k = 1:N
    % predict with accelerometer as control input
    x = F*x + Bu*a_meas(k);
    P = F*P*F' + Q;
    % update with ultrasonic when a sample arrives
    if ~isnan(z_us(k))
        y = z_us(k) - H*x;
        S = H*P*H' + R;
        if y^2/S < gate
            Kk = P*H'/S;
            x = x + Kk*y;
            P = (eye(3) - Kk*H)*P*(eye(3) - Kk*H)' + Kk*R*Kk';   % Joseph form
        else
            rejected = rejected + 1;
        end
    end
    Xk(k,:) = x.';  Sd(k,:) = sqrt(diag(P)).';
end

%% Comparison: dead reckoning (IMU only) and raw ultrasonic
p_dr = 1.0 + cumtrapz(t, cumtrapz(t, a_meas));
iu = ~isnan(z_us);
rmse = @(e) sqrt(mean(e.^2));
fprintf('Position RMSE  ultrasonic raw : %6.1f mm\n', rmse(z_us(iu) - p_true(iu))*1e3);
fprintf('Position RMSE  IMU dead-reck. : %6.1f mm\n', rmse(p_dr - p_true)*1e3);
fprintf('Position RMSE  Kalman fusion  : %6.1f mm\n', rmse(Xk(:,1) - p_true)*1e3);
fprintf('Velocity RMSE  Kalman fusion  : %6.1f mm/s\n', rmse(Xk(:,2) - v_true)*1e3);
fprintf('Estimated accel bias = %.3f (true %.3f) m/s^2\n', Xk(end,3), bias_a);
fprintf('Outlier echoes rejected: %d of %d injected\n', rejected, numel(spikes));

%% Plots
figure('Name', 'Kalman sensor fusion', 'Color', 'w', 'Position', [60 60 1100 750]);
subplot(3,1,1); hold on; grid on;
plot(t(iu), z_us(iu), '.', 'Color', [0.6 0.6 0.6]);
plot(t, p_dr, 'm', 'LineWidth', 1);
plot(t, p_true, 'k', 'LineWidth', 1.6);
plot(t, Xk(:,1), 'b', 'LineWidth', 1.3);
ylim([min(p_true) - 0.5, max(p_true) + 0.5]);
legend('Ultrasonic', 'IMU only', 'Truth', 'Kalman', 'Location', 'best');
ylabel('Position [m]'); title('Position estimate');
subplot(3,1,2); hold on; grid on;
e = Xk(:,1) - p_true;
fill([t; flipud(t)], [3*Sd(:,1); -flipud(3*Sd(:,1))]*1e3, [0.85 0.9 1], 'EdgeColor', 'none');
plot(t, e*1e3, 'b'); ylabel('Error [mm]'); legend('\pm3\sigma', 'Kalman error');
title('Estimation error stays inside the predicted 3\sigma bound');
subplot(3,1,3); hold on; grid on;
plot(t, Xk(:,3), 'b', 'LineWidth', 1.3); yline(bias_a, 'k--');
ylabel('Bias [m/s^2]'); xlabel('Time [s]'); title('Online accelerometer-bias estimate');
legend('Estimated', 'True');
