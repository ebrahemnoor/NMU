clc; clear;

% البيانات من Simulink
t = 0:0.02:10;
xs = [t' sin(t)'];
xu = [t' 0.4*sin(t+1)'];

figure

for i = 1:length(t)

    clf
    hold on

    % ===== Body =====
    rectangle('Position',[-0.3 body(i) 0.6 0.1],...
              'FaceColor','blue')

    % ===== Wheel =====
    viscircles([0 wheel(i)],0.1,'Color','black');

    % ===== Spring =====
    n = 25;
    y = linspace(wheel(i), body(i), n);
    x = 0.1*sin(linspace(0,6*pi,n));
    plot(x, y, 'r', 'LineWidth',2)

    % ===== Damper (Shock Absorber) =====
    plot([0 0],[wheel(i) body(i)],'k','LineWidth',3)

    % ===== Rod (الجزء اللي بيتحرك) =====
    plot([0 0],[body(i)-0.05 body(i)],'g','LineWidth',4)

    % ===== الشكل العام =====
    ylim([-2 2])
    xlim([-0.5 0.5])
    grid on

    title('2D Shock Absorber Simulation')

    drawnow
end