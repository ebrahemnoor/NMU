%% =====================================================================
%  PROJECT 02 : SELF-BALANCING INVERTED PENDULUM ON A CART (LQR)
% =====================================================================
%  Project idea:
%   The classic mechatronics balancing problem (same physics as a
%   Segway / self-balancing robot). A pendulum is hinged on a cart driven
%   by a motor force F. The pendulum starts tilted 11 degrees from upright
%   and the controller must catch it, keep it balanced, then move the
%   cart 0.5 m to a new position without dropping it.
%
%   Steps in the script:
%     1) Derive the linear state-space model  x' = A x + B F
%     2) Check controllability
%     3) Design an LQR gain by solving the Riccati equation ourselves
%        (Hamiltonian eigenvector method - no Control Toolbox needed)
%     4) Simulate the FULL NONLINEAR model with ode45 and force saturation
%     5) Plot the states and play an animation of the cart and pendulum
%
%  State vector: [x; x_dot; theta; theta_dot], theta = 0 is upright.
%  Requirements: base MATLAB only.
% =====================================================================
clear; clc; close all;

%% Physical parameters
P.M = 0.5;    % cart mass                     [kg]
P.m = 0.2;    % pendulum mass                 [kg]
P.b = 0.1;    % cart friction                 [N.s/m]
P.l = 0.3;    % pivot to centre of mass       [m]
P.I = 0.006;  % pendulum inertia about COM    [kg.m^2]
P.g = 9.81;
P.Fmax = 20;  % actuator force limit          [N]

%% Linearised model about the upright equilibrium
M = P.M; m = P.m; b = P.b; l = P.l; I = P.I; g = P.g;
p = I*(M + m) + M*m*l^2;
A = [0  1                      0                 0 ;
     0 -(I + m*l^2)*b/p       -(m^2*g*l^2)/p     0 ;
     0  0                      0                 1 ;
     0  m*l*b/p                m*g*l*(M + m)/p   0 ];
B = [0; (I + m*l^2)/p; 0; -m*l/p];

Co = [B, A*B, A^2*B, A^3*B];
fprintf('Controllability matrix rank = %d (needs 4)\n', rank(Co));
fprintf('Open-loop poles: %s\n', mat2str(eig(A).', 3));

%% LQR design
Q = diag([20, 1, 200, 1]);   % penalise cart position and angle most
R = 0.05;
K = lqr_hamiltonian(A, B, Q, R);
fprintf('LQR gain K = %s\n', mat2str(K, 4));
fprintf('Closed-loop poles: %s\n', mat2str(eig(A - B*K).', 3));

%% Nonlinear simulation
x0   = [0; 0; deg2rad(11); 0];
xref = @(t) [0.5*(t >= 4); 0; 0; 0];        % move cart 0.5 m at t = 4 s
ctrl = @(t, x) min(max(-K*(x - xref(t)), -P.Fmax), P.Fmax);
opts = odeset('RelTol', 1e-6, 'AbsTol', 1e-8, 'MaxStep', 1e-2);
[t, X] = ode45(@(t, x) cartpole(t, x, ctrl(t, x), P), [0 10], x0, opts);
F = arrayfun(@(k) ctrl(t(k), X(k,:).'), 1:numel(t));

%% Plots
figure('Name', 'Inverted pendulum - LQR', 'Color', 'w', 'Position', [80 80 1000 650]);
subplot(3,1,1); plot(t, X(:,1), 'LineWidth', 1.4); grid on; hold on;
plot(t, 0.5*(t >= 4), 'k--'); ylabel('Cart x [m]'); legend('x', 'reference');
title('Nonlinear simulation with LQR state feedback');
subplot(3,1,2); plot(t, rad2deg(X(:,3)), 'r', 'LineWidth', 1.4); grid on;
ylabel('\theta [deg]');
subplot(3,1,3); plot(t, F, 'm', 'LineWidth', 1.2); grid on;
ylabel('Force [N]'); xlabel('Time [s]');

%% Animation
figure('Name', 'Animation', 'Color', 'w');
ta = 0:0.03:t(end);  Xa = interp1(t, X, ta);
Lp = 2*P.l;  cw = 0.2;  ch = 0.1;
for k = 1:numel(ta)
    cla; hold on; axis equal; grid on;
    axis([-0.6 1.2 -0.25 0.8]);
    xc = Xa(k,1);  th = Xa(k,3);
    plot([-1 2], [0 0], 'k', 'LineWidth', 2);
    rectangle('Position', [xc - cw/2, 0.02, cw, ch], 'FaceColor', [0.2 0.45 0.8]);
    px = xc + Lp*sin(th);  py = ch + 0.02 + Lp*cos(th);
    plot([xc px], [ch + 0.02 py], 'k', 'LineWidth', 3);
    plot(px, py, 'o', 'MarkerSize', 14, 'MarkerFaceColor', [0.85 0.2 0.2], 'MarkerEdgeColor', 'k');
    title(sprintf('t = %.2f s   \\theta = %.1f deg', ta(k), rad2deg(th)));
    drawnow;
end

%% -------------------------------------------------------------------
function dx = cartpole(~, x, F, P)
    % Full nonlinear cart-pole dynamics, theta measured from upright
    th = x(3); w = x(4);
    Mm = [P.M + P.m,          P.m*P.l*cos(th);
          P.m*P.l*cos(th),    P.I + P.m*P.l^2];
    rhs = [F - P.b*x(2) + P.m*P.l*w^2*sin(th);
           P.m*P.g*P.l*sin(th)];
    acc = Mm \ rhs;
    dx = [x(2); acc(1); w; acc(2)];
end

function K = lqr_hamiltonian(A, B, Q, R)
    % Solves the continuous algebraic Riccati equation using the stable
    % invariant subspace of the Hamiltonian matrix, then K = R^-1 B' P.
    n = size(A, 1);
    H = [A, -B/R*B'; -Q, -A'];
    [V, D] = eig(H);
    stable = real(diag(D)) < 0;
    Vs = V(:, stable);
    Pr = real(Vs(n+1:end, :) / Vs(1:n, :));
    Pr = (Pr + Pr')/2;
    K = R \ (B' * Pr);
end
