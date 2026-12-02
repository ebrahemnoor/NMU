%% =====================================================================
%  PROJECT 09 : A* PATH PLANNING FOR A MOBILE ROBOT IN A FACTORY MAP
% =====================================================================
%  Project idea:
%   An AGV (automated guided vehicle) must travel from a loading dock to a
%   workstation inside a factory floor with walls, machines and shelves.
%   The script:
%     1) Builds an occupancy-grid map (5 cm cells, 10 m x 6 m)
%     2) Inflates every obstacle by the robot radius + safety margin
%        (configuration space), so the planner treats the robot as a point
%     3) Runs A* search on the 8-connected grid with an octile-distance
%        heuristic (optimal and admissible)
%     4) Smooths the path with line-of-sight shortcutting so the robot
%        drives straight segments instead of grid zig-zags
%     5) Reports path length, nodes expanded and compares with Dijkstra
%        (A* with zero heuristic) to show the speed-up
%
%  Requirements: base MATLAB only.
% =====================================================================
clear; clc; close all;

%% 1) Map
res = 0.05;  W = 10;  Hh = 6;
nx = round(W/res);  ny = round(Hh/res);
map = false(ny, nx);
box = @(x1, y1, x2, y2) deal(max(1, round(y1/res)+1):min(ny, round(y2/res)), ...
                             max(1, round(x1/res)+1):min(nx, round(x2/res)));
obst = [0 0 10 0.1; 0 5.9 10 6; 0 0 0.1 6; 9.9 0 10 6;   % outer walls
        3 0 3.2 4.2;  6 1.8 6.2 6;                         % inner walls
        1 4.5 2.4 5.2; 4 1 5.2 2.2; 4.2 3.3 5.4 4.6;       % machines
        7.2 0.8 9 1.2; 7.2 2.2 9 2.6; 7.2 3.6 9 4.0];      % shelves
for i = 1:size(obst, 1)
    [r, c] = box(obst(i,1), obst(i,2), obst(i,3), obst(i,4));
    map(r, c) = true;
end

%% 2) Inflate obstacles (robot radius 0.25 m + 0.05 m margin)
rad = ceil(0.30/res);
[ox, oy] = meshgrid(-rad:rad);  disk = (ox.^2 + oy.^2) <= rad^2;
cmap = conv2(double(map), double(disk), 'same') > 0;

start = [0.6 0.6];  goal = [9.3 5.3];
s = world2cell(start, res);  gcell = world2cell(goal, res);
if cmap(s(1), s(2)) || cmap(gcell(1), gcell(2)), error('Start or goal inside an obstacle'); end

%% 3) A* and Dijkstra
tic; [path, nexp, cost] = astar(cmap, s, gcell, 1); tA = toc;
tic; [~, nexpD, costD] = astar(cmap, s, gcell, 0); tD = toc;
fprintf('A*       : length %.2f m, %6d nodes expanded, %.3f s\n', cost*res, nexp, tA);
fprintf('Dijkstra : length %.2f m, %6d nodes expanded, %.3f s\n', costD*res, nexpD, tD);

%% 4) Smoothing by line-of-sight shortcuts
sm = path(1,:);  i = 1;
while i < size(path, 1)
    j = size(path, 1);
    while j > i + 1 && ~line_free(cmap, path(i,:), path(j,:)), j = j - 1; end
    sm(end+1,:) = path(j,:); %#ok<AGROW>
    i = j;
end
L_sm = sum(vecnorm(diff(sm), 2, 2))*res;
fprintf('Smoothed : length %.2f m, %d waypoints (from %d grid cells)\n', L_sm, size(sm,1), size(path,1));
disp('Waypoints for the robot controller [x y] in metres:');
disp(round((sm(:,[2 1]) - 0.5)*res, 2));

%% 5) Plot
figure('Name', 'A* path planning', 'Color', 'w', 'Position', [60 60 1100 650]);
img = ones(ny, nx, 3);
img(repmat(cmap & ~map, 1, 1, 3)) = 0.8;
img(repmat(map, 1, 1, 3)) = 0.15;
image([0 W], [0 Hh], img); set(gca, 'YDir', 'normal'); axis equal tight; hold on;
plot((path(:,2) - 0.5)*res, (path(:,1) - 0.5)*res, 'Color', [0.95 0.5 0.1], 'LineWidth', 1.2);
plot((sm(:,2) - 0.5)*res, (sm(:,1) - 0.5)*res, 'b-o', 'LineWidth', 2, 'MarkerFaceColor', 'b');
plot(start(1), start(2), 'gp', 'MarkerSize', 16, 'MarkerFaceColor', 'g');
plot(goal(1), goal(2), 'rp', 'MarkerSize', 16, 'MarkerFaceColor', 'r');
legend('A* grid path', 'Smoothed path', 'Start (dock)', 'Goal (workstation)', 'Location', 'southoutside', 'Orientation', 'horizontal');
title('Factory map (dark = obstacles, grey = inflated safety zone)');
xlabel('x [m]'); ylabel('y [m]');

%% -------------------------------------------------------------------
function c = world2cell(p, res)
    c = [floor(p(2)/res) + 1, floor(p(1)/res) + 1];   % [row col]
end

function [path, nexp, cost] = astar(occ, s, g, useH)
    [ny, nx] = size(occ);
    G = inf(ny, nx);  F = inf(ny, nx);  parent = zeros(ny, nx);  closed = false(ny, nx);
    hfun = @(r, c) useH*(max(abs(r-g(1)), abs(c-g(2))) + (sqrt(2)-1)*min(abs(r-g(1)), abs(c-g(2))));
    G(s(1), s(2)) = 0;  F(s(1), s(2)) = hfun(s(1), s(2));
    moves = [-1 -1; -1 0; -1 1; 0 -1; 0 1; 1 -1; 1 0; 1 1];
    mcost = vecnorm(moves, 2, 2);
    open = sub2ind([ny nx], s(1), s(2));  nexp = 0;
    while ~isempty(open)
        [~, k] = min(F(open));  cur = open(k);  open(k) = [];
        if closed(cur), continue; end
        closed(cur) = true;  nexp = nexp + 1;
        [r, c] = ind2sub([ny nx], cur);
        if r == g(1) && c == g(2), break; end
        for m = 1:8
            rr = r + moves(m,1);  cc = c + moves(m,2);
            if rr < 1 || rr > ny || cc < 1 || cc > nx || occ(rr, cc) || closed(rr, cc), continue; end
            if moves(m,1) ~= 0 && moves(m,2) ~= 0 && (occ(r, cc) || occ(rr, c)), continue; end  % no corner cutting
            ng = G(r, c) + mcost(m);
            if ng < G(rr, cc)
                G(rr, cc) = ng;  F(rr, cc) = ng + hfun(rr, cc);
                parent(rr, cc) = cur;
                open(end+1) = sub2ind([ny nx], rr, cc); %#ok<AGROW>
            end
        end
    end
    cost = G(g(1), g(2));
    if isinf(cost), error('No path found'); end
    idx = sub2ind([ny nx], g(1), g(2));  path = [];
    while idx ~= 0
        [r, c] = ind2sub([ny nx], idx);  path = [r c; path]; %#ok<AGROW>
        idx = parent(idx);
    end
end

function ok = line_free(occ, a, b)
    n = ceil(2*max(abs(b - a))) + 1;
    r = round(linspace(a(1), b(1), n));  c = round(linspace(a(2), b(2), n));
    ok = ~any(occ(sub2ind(size(occ), r, c)));
end
