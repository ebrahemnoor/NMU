%% =====================================================================
%  PROJECT 10 : MOTOR BEARING FAULT DETECTION BY VIBRATION ANALYSIS
% =====================================================================
%  Project idea:
%   Predictive maintenance: an accelerometer on an induction-motor housing
%   records vibration at 20 kHz. A damaged ball bearing (6204) produces a
%   tiny impact every time a ball rolls over the defect; each impact rings
%   the housing resonance (~3.2 kHz). Those impacts are buried in shaft
%   unbalance vibration and noise, so they are invisible in the normal
%   FFT. The script implements the industrial "envelope analysis" method:
%     1) Compute bearing defect frequencies (BPFO, BPFI, BSF, FTF) from
%        bearing geometry and shaft speed
%     2) Simulate a HEALTHY and an OUTER-RACE-FAULT vibration signal
%     3) Band-pass filter around the resonance (FFT-domain filter)
%     4) Hilbert transform -> envelope -> envelope spectrum
%     5) Automatic diagnosis: compare energy at BPFO harmonics with the
%        local noise floor and print a HEALTHY / FAULT verdict, plus RMS
%        and kurtosis condition indicators
%
%  Requirements: base MATLAB only (Hilbert transform written from scratch).
% =====================================================================
clear; clc; close all;
rng(11);

%% 1) Bearing 6204 geometry and defect frequencies
rpm = 1480;  fr = rpm/60;                 % shaft frequency [Hz]
nb = 8;  d = 7.94;  Dp = 33.5;  phi = 0;  % balls, ball dia, pitch dia [mm], contact angle
ratio = d/Dp*cos(phi);
BPFO = nb/2*fr*(1 - ratio);
BPFI = nb/2*fr*(1 + ratio);
BSF  = Dp/(2*d)*fr*(1 - ratio^2);
FTF  = fr/2*(1 - ratio);
fprintf('Shaft %.2f Hz | BPFO %.1f | BPFI %.1f | BSF %.1f | FTF %.1f Hz\n', fr, BPFO, BPFI, BSF, FTF);

%% 2) Signals
fs = 20000;  T = 2;  t = (0:1/fs:T - 1/fs).';  N = numel(t);
base = 0.8*sin(2*pi*fr*t) + 0.3*sin(2*pi*2*fr*t + 0.5) + 0.15*sin(2*pi*50*t);   % unbalance, misalignment, line
noise = 0.35*randn(N, 1);
healthy = base + noise;

fres = 3200;  zeta = 0.04;  amp = 1.2;
impulses = zeros(N, 1);
ti = 0.01:1/BPFO:T;
ti = ti + 0.02/BPFO*randn(size(ti));             % ~2 % slip jitter
impulses(min(N, max(1, round(ti*fs) + 1))) = amp;
th = (0:round(0.01*fs)).'/fs;
ring = exp(-zeta*2*pi*fres*th).*sin(2*pi*fres*sqrt(1 - zeta^2)*th);
resp = conv(impulses, ring);  resp = resp(1:N);      % causal ringing
faulty = base + noise + resp;

%% 3-4) Envelope analysis
band = [fres - 800, fres + 800];
[f_env, E_h] = envelope_spectrum(healthy, fs, band);
[~,     E_f] = envelope_spectrum(faulty,  fs, band);

%% 5) Diagnosis
fprintf('\n%-10s %8s %10s %14s %s\n', 'Signal', 'RMS', 'Kurtosis', 'BPFO SNR [dB]', 'Verdict');
sigs = {healthy, faulty};  E = {E_h, E_f};  labels = {'Healthy', 'Faulty'};
for k = 1:2
    x = sigs{k};
    kurt = mean((x - mean(x)).^4)/var(x, 1)^2;
    snr = harmonic_snr(f_env, E{k}, BPFO, 3);
    verdict = 'HEALTHY';
    if snr > 6, verdict = 'OUTER-RACE FAULT'; end
    fprintf('%-10s %8.3f %10.2f %14.1f  %s\n', labels{k}, sqrt(mean(x.^2)), kurt, snr, verdict);
end

%% Plots
[f1, S_h] = amp_spectrum(healthy, fs);  [~, S_f] = amp_spectrum(faulty, fs);
figure('Name', 'Bearing fault detection', 'Color', 'w', 'Position', [50 50 1150 800]);
subplot(3,2,1); plot(t*1e3, healthy); xlim([0 200]); grid on; title('Healthy - time'); ylabel('g');
subplot(3,2,2); plot(t*1e3, faulty, 'r'); xlim([0 200]); grid on; title('Faulty - time');
subplot(3,2,3); plot(f1, S_h); xlim([0 5000]); grid on; title('Healthy - FFT'); ylabel('|X|');
subplot(3,2,4); plot(f1, S_f, 'r'); xlim([0 5000]); grid on; title('Faulty - FFT (fault hidden near resonance)');
subplot(3,2,5); plot(f_env, E_h); xlim([0 500]); grid on; hold on;
title('Healthy - envelope spectrum'); xlabel('Hz'); ylabel('|Env|');
subplot(3,2,6); plot(f_env, E_f, 'r'); xlim([0 500]); grid on; hold on;
title('Faulty - envelope spectrum'); xlabel('Hz');
yl = ylim;
for h = 1:3
    plot(h*BPFO*[1 1], yl, 'k--');
    text(h*BPFO, yl(2)*0.92, sprintf(' %dxBPFO', h), 'FontSize', 8);
end

%% -------------------------------------------------------------------
function [f, A] = amp_spectrum(x, fs)
    N = numel(x);  X = fft(x .* hann_win(N));
    A = 2*abs(X(1:floor(N/2)))/N;  f = (0:floor(N/2) - 1).'*fs/N;
end

function [f, A] = envelope_spectrum(x, fs, band)
    N = numel(x);  f_all = (0:N-1).'*fs/N;
    X = fft(x - mean(x));
    % ideal band-pass (positive and mirrored negative frequencies)
    mask = (f_all >= band(1) & f_all <= band(2)) | (f_all >= fs - band(2) & f_all <= fs - band(1));
    xb = real(ifft(X .* mask));
    env = abs(analytic(xb));
    [f, A] = amp_spectrum(env - mean(env), fs);
end

function z = analytic(x)
    % Hilbert transform via FFT: zero negative frequencies, double positive
    N = numel(x);  X = fft(x);  h = zeros(N, 1);
    if mod(N, 2) == 0, h([1 N/2+1]) = 1; h(2:N/2) = 2;
    else, h(1) = 1; h(2:(N+1)/2) = 2; end
    z = ifft(X .* h);
end

function w = hann_win(N)
    w = 0.5 - 0.5*cos(2*pi*(0:N-1).'/(N-1));
end

function snr = harmonic_snr(f, A, f0, nh)
    % mean peak at the first nh harmonics vs median noise floor around them
    pk = zeros(nh, 1);  fl = zeros(nh, 1);
    for h = 1:nh
        near = abs(f - h*f0) <= 3;
        side = abs(f - h*f0) > 6 & abs(f - h*f0) <= 25;
        pk(h) = max(A(near));  fl(h) = median(A(side));
    end
    snr = 20*log10(mean(pk)/mean(fl));
end
