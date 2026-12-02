%% =====================================================================
%  PROJECT 04 : DIFFERENTIAL-DRIVE MOBILE ROBOT - PURE PURSUIT PATH TRACKING
% =====================================================================
%  Project idea:
%   An autonomous 2-wheel robot (wheel radius 33 mm, track width 150 mm,
%   matching chassis drawing MCT-07) must follow a list of waypoints in a
%   warehouse-like route. The script implements the Pure Pursuit algorithm
%   used on real robots and autonomous cars:
%     - look-ahead point search on the path
%     - curvature command  k = 2*sin(alpha)/Ld
%     - conversion to left/right wheel speeds with motor saturation
%     - speed reduction on sharp turns and when approaching the goal
%   It reports the cross-track error and plots the robot trajectory, wheel
%   speeds and tracking error, then animates the robot.
%
%  Requirements: base MATLAB only.
% =====================================================================
clear; clc; close all;

%% Robot parameters
r = 0.033;      % wheel radius        [m]
Lw = 0.15;      % track width         [m]
wmax = 15;      % max wheel speed     [rad/s]  (~145 rpm motor)
vmax = 0.35;    % nominal forward speed [m/s]
Ld = 0.25;      % look-ahead distance [m]

%% Path: waypoints, densified to 1 cm spacing
wp = [0 0; 2 0; 2.5 0.5; 2.5 2; 1.5 2.5; 0.5 2; 0.5 1; 1.5 1; 1.5 1.6];
path = densify(wp, 0.01);

%% Simulation
dt = 0.02;  Tmax = 60;
x = [0; -0.25; deg2rad(30)];      % start off the path with heading error
idx = 1;  H = [];
for t = 0:dt:Tmax
    % nearest path point (search forward only, keeps progress monotonic)
    win = idx:min(idx + 200, size(path, 1));
    [~, j] = min(vecnorm(path(win,:) - x(1:2).', 2, 2));
    idx = win(j);
    cte = norm(path(idx,:) - x(1:2).');

    % look-ahead point
    d = vecnorm(path(idx:end,:) - x(1:2).', 2, 2);
    la = find(d >= Ld, 1);
    if isempty(la), goal = path(end,:); else, goal = path(idx + la - 1,:); end

    % pure pursuit law
    dx = goal - x(1:2).';
    alpha = atan2(dx(2), dx(1)) - x(3);
    alpha = atan2(sin(alpha), cos(alpha));
    kappa = 2*sin(alpha)/Ld;
    dist_goal = norm(path(end,:) - x(1:2).');
    v = vmax / (1 + 1.5*abs(kappa)*Lw) * min(1, dist_goal/0.4);
    w = v*kappa;

    % wheel speeds + saturation (keeps turning ratio)
    wR = (v + w*Lw/2)/r;  wL = (v - w*Lw/2)/r;
    sc = max([1, abs(wR)/wmax, abs(wL)/wmax]);
    wR = wR/sc;  wL = wL/sc;
    v = r*(wR + wL)/2;  w = r*(wR - wL)/Lw;

    H(end+1,:) = [t, x.', wL, wR, cte, v]; %#ok<SAGROW>
    if dist_goal < 0.02, break; end

    % unicycle kinematics (exact integration for constant v, w)
    if abs(w) < 1e-6
        x = x + [v*dt*cos(x(3)); v*dt*sin(x(3)); 0];
    else
        x = x + [v/w*(sin(x(3)+w*dt) - sin(x(3)));
                -v/w*(cos(x(3)+w*dt) - cos(x(3)));
                 w*dt];
    end
end
t = H(:,1);  X = H(:,2:4);
fprintf('Goal reached in %.1f s\n', t(end));
fprintf('Cross-track error: mean = %.1f mm, max (after 3 s) = %.1f mm\n', ...
        mean(H(:,7))*1e3, max(H(t > 3, 7))*1e3);

%% Plots
figure('Name', 'Pure pursuit', 'Color', 'w', 'Position', [60 60 1100 600]);
subplot(2,2,[1 3]); hold on; axis equal; grid on;
plot(path(:,1), path(:,2), 'k--', 'LineWidth', 1);
plot(wp(:,1), wp(:,2), 'ks', 'MarkerFaceColor', 'y');
plot(X(:,1), X(:,2), 'b', 'LineWidth', 1.8);
legend('Reference path', 'Waypoints', 'Robot'); title('Trajectory');
xlabel('x [m]'); ylabel('y [m]');
subplot(2,2,2); plot(t, H(:,5:6), 'LineWidth', 1.2); grid on;
yline(wmax, 'r:'); legend('\omega_L', '\omega_R'); ylabel('rad/s'); title('Wheel speeds');
subplot(2,2,4); plot(t, H(:,7)*1e3, 'LineWidth', 1.2); grid on;
ylabel('mm'); xlabel('Time [s]'); title('Cross-track error');

%% Animation
figure('Name', 'Robot animation', 'Color', 'w');
body = [-0.1 0.1 0.1 -0.1; -0.075 -0.075 0.075 0.075];
for k = 1:5:numel(t)
    cla; hold on; axis equal; grid on; axis([-0.4 3 -0.5 3]);
    plot(path(:,1), path(:,2), 'k--');
    plot(X(1:k,1), X(1:k,2), 'b', 'LineWidth', 1.5);
    Rm = [cos(X(k,3)) -sin(X(k,3)); sin(X(k,3)) cos(X(k,3))];
    B = Rm*body + X(k,1:2).';
    fill(B(1,:), B(2,:), [0.3 0.6 0.9]);
    quiver(X(k,1), X(k,2), 0.15*cos(X(k,3)), 0.15*sin(X(k,3)), 0, 'r', 'LineWidth', 2);
    title(sprintf('t = %.1f s', t(k))); drawnow;
end

%% -------------------------------------------------------------------
function P = densify(wp, ds)
    P = wp(1,:);
    for i = 1:size(wp,1) - 1
        n = max(2, ceil(norm(wp(i+1,:) - wp(i,:))/ds));
        s = linspace(0, 1, n).';
        P = [P; wp(i,:) + s(2:end).*(wp(i+1,:) - wp(i,:))]; %#ok<AGROW>
    end
end
