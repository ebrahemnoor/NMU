%% =====================================================================
%  PROJECT 03 : 2-DOF PLANAR ROBOT ARM - KINEMATICS & PATH DRAWING
% =====================================================================
%  Project idea:
%   A 2-link SCARA-style arm (link lengths 120 mm and 100 mm, same as
%   drawing MCT-05) must draw a heart shape with its pen. The script:
%     1) Builds the target Cartesian path and checks every point is
%        inside the reachable workspace
%     2) Solves analytic INVERSE kinematics (elbow-up and elbow-down)
%     3) Verifies the result with FORWARD kinematics (error ~ 1e-15 m)
%     4) Computes the Jacobian, joint velocities for a constant pen speed,
%        and the manipulability (distance from singularity)
%     5) Plots the workspace and joint trajectories, and animates the arm
%        drawing the shape
%
%  Requirements: base MATLAB only.
% =====================================================================
clear; clc; close all;

L1 = 0.12;  L2 = 0.10;            % link lengths [m]
elbow = -1;                       % -1 = elbow-up, +1 = elbow-down

%% 1) Target path : heart curve, re-sampled to constant pen speed
s  = linspace(0, 2*pi, 2000);
hx = 16*sin(s).^3;
hy = 13*cos(s) - 5*cos(2*s) - 2*cos(3*s) - cos(4*s);
scale = 0.0022;  cx = 0.11;  cy = 0.07;
P  = [cx + scale*hx; cy + scale*hy];

seg = [0, cumsum(vecnorm(diff(P, 1, 2)))];     % arc length
v_pen = 0.03;                                  % pen speed [m/s]
T  = seg(end)/v_pen;   dt = 0.02;   t = 0:dt:T;
P  = [interp1(seg, P(1,:), t*v_pen); interp1(seg, P(2,:), t*v_pen)];

r = vecnorm(P);
if any(r > L1 + L2) || any(r < abs(L1 - L2))
    error('Path leaves the reachable workspace!');
end
fprintf('Path length = %.1f mm, drawing time = %.1f s\n', seg(end)*1e3, T);

%% 2) Inverse kinematics
q = zeros(2, numel(t));
for k = 1:numel(t)
    q(:,k) = ik2(P(1,k), P(2,k), L1, L2, elbow);
end
q = unwrap(q, [], 2);

%% 3) Forward kinematics check
Pfk = fk2(q, L1, L2);
fprintf('Max FK/IK position error = %.2e m\n', max(vecnorm(Pfk - P)));

%% 4) Jacobian, joint velocities, manipulability
Pdot = gradient(P, dt);
qdot = zeros(size(q));  manip = zeros(1, numel(t));
for k = 1:numel(t)
    Jk = jac2(q(:,k), L1, L2);
    qdot(:,k) = Jk \ Pdot(:,k);
    manip(k) = abs(det(Jk));         % = L1*L2*|sin(q2)|
end
fprintf('Max joint speeds: q1 = %.1f deg/s, q2 = %.1f deg/s\n', ...
        max(abs(rad2deg(qdot(1,:)))), max(abs(rad2deg(qdot(2,:)))));
fprintf('Minimum manipulability = %.2e m^2 (0 = singular)\n', min(manip));

%% 5) Plots
figure('Name', '2-link arm', 'Color', 'w', 'Position', [60 60 1150 650]);
subplot(2,3,[1 4]); hold on; axis equal; grid on;
th = linspace(0, 2*pi, 300);
fill((L1+L2)*cos(th), (L1+L2)*sin(th), [0.93 0.96 1], 'EdgeColor', [0.6 0.7 0.9]);
fill(abs(L1-L2)*cos(th), abs(L1-L2)*sin(th), 'w', 'EdgeColor', [0.6 0.7 0.9]);
plot(P(1,:), P(2,:), 'r', 'LineWidth', 1.5);
title('Workspace and target path'); xlabel('x [m]'); ylabel('y [m]');
subplot(2,3,2); plot(t, rad2deg(q), 'LineWidth', 1.3); grid on;
title('Joint angles'); ylabel('deg'); legend('q_1', 'q_2');
subplot(2,3,3); plot(t, rad2deg(qdot), 'LineWidth', 1.3); grid on;
title('Joint speeds'); ylabel('deg/s');
subplot(2,3,5); plot(t, manip*1e4, 'LineWidth', 1.3); grid on;
title('Manipulability |det J|'); ylabel('cm^2'); xlabel('Time [s]');
subplot(2,3,6); plot(t, vecnorm(Pfk - P)*1e3, 'LineWidth', 1.3); grid on;
title('FK check error'); ylabel('mm'); xlabel('Time [s]');

%% Animation
figure('Name', 'Arm drawing animation', 'Color', 'w');
for k = 1:4:numel(t)
    cla; hold on; axis equal; grid on; axis([-0.05 0.23 -0.05 0.2]);
    j1 = [L1*cos(q(1,k)); L1*sin(q(1,k))];
    j2 = Pfk(:,k);
    plot(P(1,:), P(2,:), ':', 'Color', [0.8 0.8 0.8]);
    plot(Pfk(1,1:k), Pfk(2,1:k), 'r', 'LineWidth', 2);
    plot([0 j1(1) j2(1)], [0 j1(2) j2(2)], '-o', 'LineWidth', 4, ...
         'Color', [0.2 0.3 0.6], 'MarkerFaceColor', 'k');
    title(sprintf('t = %.1f s', t(k))); drawnow;
end

%% -------------------------------------------------------------------
function q = ik2(x, y, L1, L2, elbow)
    c2 = (x^2 + y^2 - L1^2 - L2^2) / (2*L1*L2);
    c2 = min(max(c2, -1), 1);
    s2 = elbow*sqrt(1 - c2^2);
    q2 = atan2(s2, c2);
    q1 = atan2(y, x) - atan2(L2*s2, L1 + L2*c2);
    q  = [q1; q2];
end

function P = fk2(q, L1, L2)
    P = [L1*cos(q(1,:)) + L2*cos(q(1,:) + q(2,:));
         L1*sin(q(1,:)) + L2*sin(q(1,:) + q(2,:))];
end

function J = jac2(q, L1, L2)
    s1 = sin(q(1)); c1 = cos(q(1)); s12 = sin(q(1)+q(2)); c12 = cos(q(1)+q(2));
    J = [-L1*s1 - L2*s12, -L2*s12;
          L1*c1 + L2*c12,  L2*c12];
end
