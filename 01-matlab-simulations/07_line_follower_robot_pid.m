%% =====================================================================
%  PROJECT 07 : LINE-FOLLOWING ROBOT WITH A 5-SENSOR IR ARRAY AND PID
% =====================================================================
%  Project idea:
%   Simulates a competition line-follower robot. Five IR reflectance
%   sensors (like a TCRT5000 array) are mounted 6 cm in front of the
%   wheels. Each sensor sees a smooth reflectance curve when it passes
%   over the 18 mm black line, plus electrical noise. The firmware logic is
%   reproduced exactly:
%     - weighted-average line position from the 5 readings
%     - "line lost" detection, then turning towards the side last seen
%     - PID steering on the line position, differential wheel commands
%   The script compares a P controller against a tuned PID on the same
%   track and reports lap time, mean tracking error and line-loss events.
%
%  Requirements: base MATLAB only.
% =====================================================================
clear; clc; close all;
rng(3);

%% Track (closed curve with tight S-bends), 1 mm resolution
s = linspace(0, 2*pi, 6000).';  s(end) = [];
track = [1.1*cos(s) + 0.15*cos(2*s), 0.65*sin(s) + 0.18*sin(3*s)];
track_len = sum(vecnorm(diff([track; track(1,:)]), 2, 2));
fprintf('Track length = %.2f m\n', track_len);

%% Robot / sensor geometry
R.v = 0.45;                         % forward speed [m/s]
R.Lw = 0.12;  R.r = 0.021;          % track width, wheel radius
R.sens_y = [-0.03 -0.015 0 0.015 0.03];   % lateral sensor offsets [m]
R.sens_x = 0.06;                    % sensors ahead of axle [m]
R.line_w = 0.009;                   % half width of the reflectance curve
R.wmax = 40;                        % wheel speed limit [rad/s]

cases = {'P only', [90 0 0]; 'PID', [110 25 3.2]};
figure('Name', 'Line follower', 'Color', 'w', 'Position', [60 60 1150 600]);
subplot(2,2,[1 3]); hold on; axis equal; grid on;
plot(track([1:end 1],1), track([1:end 1],2), 'Color', [0.15 0.15 0.15], 'LineWidth', 6);
cols = [0.9 0.3 0.1; 0.1 0.6 0.9];
for c = 1:size(cases, 1)
    out = simulate(track, R, cases{c,2}, 25);
    subplot(2,2,[1 3]); plot(out.X(:,1), out.X(:,2), 'Color', cols(c,:), 'LineWidth', 1.3);
    subplot(2,2,2); hold on; plot(out.t, out.err*1e3, 'Color', cols(c,:)); grid on;
    subplot(2,2,4); hold on; plot(out.t, out.wheels(:,2) - out.wheels(:,1), 'Color', cols(c,:)); grid on;
    fprintf('%-7s lap time = %5.2f s | mean |error| = %5.1f mm | line lost %d times\n', ...
            cases{c,1}, out.lap, mean(abs(out.err))*1e3, out.lost);
end
subplot(2,2,[1 3]); title('Track and robot paths'); legend(['Line', cases(:,1)']);
subplot(2,2,2); ylabel('mm'); title('Line position seen by the array'); legend(cases(:,1));
subplot(2,2,4); ylabel('\omega_R - \omega_L [rad/s]'); xlabel('Time [s]'); title('Steering effort');

%% -------------------------------------------------------------------
function out = simulate(track, R, g, Tsim)
    Kp = g(1); Ki = g(2); Kd = g(3);
    dt = 0.002;  N = round(Tsim/dt);
    tang = track(2,:) - track(1,:);
    x = [track(1,:), atan2(tang(2), tang(1))];       % start on the line
    integ = 0; prev = 0; last_seen = 0; lost = 0; was_lost = false;
    idx_prev = 1; progress = 0; lap = NaN; n = size(track, 1);
    out.t = (0:N-1).'*dt;  out.X = zeros(N, 3);  out.err = zeros(N,1);  out.wheels = zeros(N,2);
    for k = 1:N
        % --- sensor model
        c = cos(x(3)); sn = sin(x(3));
        sx = x(1) + R.sens_x*c - R.sens_y*sn;
        sy = x(2) + R.sens_x*sn + R.sens_y*c;
        near = track(mod(idx_prev - 1 + (-300:600), n) + 1, :);   % local track segment
        refl = zeros(1, 5);
        for i = 1:5
            d = min((near(:,1) - sx(i)).^2 + (near(:,2) - sy(i)).^2);
            refl(i) = exp(-d/R.line_w^2);
        end
        refl = min(max(refl + 0.03*randn(1,5), 0), 1);
        % --- firmware: line position and loss handling
        if sum(refl) < 0.25
            pos = 0.04*sign(last_seen + eps);          % spin toward last side
            if ~was_lost, lost = lost + 1; end
            was_lost = true;
        else
            pos = sum(R.sens_y.*refl)/sum(refl);
            last_seen = pos; was_lost = false;
        end
        % --- PID (derivative on error, clamped integral)
        integ = min(max(integ + pos*dt, -0.02), 0.02);
        deriv = (pos - prev)/dt;  prev = pos;
        w = Kp*pos + Ki*integ + Kd*deriv;
        v = R.v / (1 + 0.6*abs(pos)/0.03);              % slow down in curves
        wR = (v + w*R.Lw/2)/R.r;  wL = (v - w*R.Lw/2)/R.r;
        scl = max([1, abs(wR)/R.wmax, abs(wL)/R.wmax]);
        wR = wR/scl; wL = wL/scl;
        v = R.r*(wR + wL)/2;  w = R.r*(wR - wL)/R.Lw;
        x = x + [v*cos(x(3)), v*sin(x(3)), w]*dt;
        % --- lap counter from nearest track index
        win = mod(idx_prev - 1 + (-30:300), n) + 1;
        [~, j] = min((track(win,1) - x(1)).^2 + (track(win,2) - x(2)).^2);
        idx = win(j);  progress = progress + mod(idx - idx_prev + n/2, n) - n/2;
        idx_prev = idx;
        if isnan(lap) && progress >= n, lap = k*dt; end
        out.X(k,:) = x;  out.err(k) = pos;  out.wheels(k,:) = [wL wR];
    end
    out.lap = lap;  out.lost = lost;
end
