%% ========================================================================
%  FRA271 LAB 2.3: BLDC MOTOR — FIGURE GENERATOR FROM SCOPE READINGS
%  ครอบคลุมความเร็ว BEMF (1500–5000 RPM, n=3) & Phase Shift 120 deg
%  Outputs: Fig3_1 to Fig3_3 (300 DPI) in Lab23_Figures/
% =========================================================================
clear; clc; close all;

p_poles = 7; % จำนวนคู่ขั้วแม่เหล็ก (Pole pairs)
target_rpm = [1500, 2000, 3000, 4000, 5000];

% ความถี่ไฟฟ้า f_e = 1 / Delta_X (Hz) อ่านจาก Cursor ของแต่ละรูป
fe_trials = [ ...
    183.2, 174.2, 173.6;  % 1500 RPM (T1, T2, T3)
    230.4, 232.6, 234.7;  % 2000 RPM (T1, T2, T3)
    335.6, 347.2, 349.7;  % 3000 RPM (T1, T2, T3)
    480.8, 463.0, 463.0;  % 4000 RPM (T1, T2, T3)
    581.4, 574.7, 574.7   % 5000 RPM (T1, T2, T3)
];

rpm_trials = 60 * fe_trials / p_poles;
rpm_mean   = mean(rpm_trials, 2);
rpm_sd     = std(rpm_trials, 0, 2);
fe_mean    = mean(fe_trials, 2);
err_pct    = (rpm_mean - target_rpm') ./ target_rpm' * 100;

outDir = 'Lab23_Figures';
if ~exist(outDir, 'dir'), mkdir(outDir); end

C_blue   = [0.00, 0.45, 0.74];
C_orange = [0.85, 0.33, 0.10];
C_green  = [0.13, 0.58, 0.25];

%% --- รูปที่ 3.1: Measured RPM & Electrical Frequency vs Target RPM ---
fig = newLightFig(1040, 460);
subplot(1,2,1); hold on; grid on;
plot([1000 5500], [1000 5500], 'k--', 'LineWidth', 1.4, 'DisplayName', 'Ideal 1:1 Line');
errorbar(target_rpm, rpm_mean, rpm_sd, 'o-', 'Color', C_blue, 'MarkerFaceColor', C_blue, ...
    'MarkerSize', 6.5, 'LineWidth', 1.8, 'CapSize', 5, 'DisplayName', 'Measured from BEMF (Mean \pm SD, n = 3)');
for k = 1:numel(target_rpm)
    plot(repmat(target_rpm(k), 1, 3), rpm_trials(k,:), 'ko', 'MarkerSize', 4, ...
        'MarkerFaceColor', [0.7 0.7 0.7], 'HandleVisibility', 'off');
end
xlabel('Target Speed (RPM)'); ylabel('Measured Speed from BEMF (RPM)');
title('(a) Speed Tracking Linearity & Repeatability (p = 7)');
xlim([1000 5500]); ylim([1000 5500]);
legend('Location', 'northwest', 'FontSize', 9.5);

subplot(1,2,2); hold on; grid on;
f_line = linspace(1000, 5500, 100) * p_poles / 60;
plot(linspace(1000, 5500, 100), f_line, '--', 'Color', [0.4 0.4 0.4], 'LineWidth', 1.3, ...
    'DisplayName', 'Theory: f_e = p \cdot RPM / 60');
plot(target_rpm, fe_mean, 's-', 'Color', C_orange, 'MarkerFaceColor', C_orange, ...
    'MarkerSize', 6.5, 'LineWidth', 1.8, 'DisplayName', 'Measured f_e (Mean, n = 3)');
xlabel('Target Speed (RPM)'); ylabel('Electrical Frequency, f_e (Hz)');
title('(b) Electrical Frequency vs Motor Speed');
xlim([1000 5500]); ylim([100 660]);
legend('Location', 'northwest', 'FontSize', 9.5);
saveFig(fig, fullfile(outDir, 'Fig3_1_BLDC_Speed_Linearity.png'));

%% --- รูปที่ 3.2: Per-Trial Scatter & Percentage Error ---
fig = newLightFig(1020, 440);
subplot(1,2,1); hold on; grid on;
x_idx = 1:numel(target_rpm);
for tr = 1:3
    plot(x_idx, rpm_trials(:, tr), 'o--', 'LineWidth', 1.2, 'MarkerSize', 6, ...
        'DisplayName', sprintf('Trial %d', tr));
end
plot(x_idx, target_rpm, 'k-', 'LineWidth', 1.8, 'DisplayName', 'Target RPM');
xticks(x_idx); xticklabels(string(target_rpm));
xlabel('Target Speed Setpoint (RPM)'); ylabel('Measured Speed (RPM)');
title('(a) Trial-by-Trial Speed Distribution (T1 – T3)');
ylim([1200 5400]); legend('Location', 'northwest', 'FontSize', 9.5);

subplot(1,2,2); hold on; grid on;
bar(x_idx, err_pct, 0.52, 'FaceColor', C_green);
yline(0, 'k-', 'LineWidth', 1.1);
for k = 1:numel(err_pct)
    va = 'bottom'; dy = 0.15;
    if err_pct(k) < 0, va = 'top'; dy = -0.15; end
    text(k, err_pct(k) + dy, sprintf('%+.2f%%', err_pct(k)), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', va, 'FontSize', 9.5, 'FontWeight', 'bold');
end
xticks(x_idx); xticklabels(string(target_rpm));
xlabel('Target Speed Setpoint (RPM)'); ylabel('Speed Error vs Target (%)');
title('(b) Percentage Speed Error Across Setpoints');
ylim([-2.5 2.2]);
saveFig(fig, fullfile(outDir, 'Fig3_2_BLDC_Trial_Error.png'));

%% --- รูปที่ 3.3: 3-Phase 120 deg Phase Shift Verification (from 2B & 2C) ---
ang_meas = [122.12, 119.58];

fig = newLightFig(980, 430);
subplot(1,2,1); hold on; grid on;
theta = linspace(0, 4*pi, 800);
plot(rad2deg(theta), sin(theta),          '-', 'Color', [0.80 0.65 0.00], 'LineWidth', 1.8, 'DisplayName', 'Phase A (CH1, 0^\circ)');
plot(rad2deg(theta), sin(theta - 2*pi/3), '-', 'Color', [0.00 0.60 0.70], 'LineWidth', 1.8, 'DisplayName', 'Phase B (CH2, 120^\circ)');
plot(rad2deg(theta), sin(theta - 4*pi/3), '-', 'Color', [0.70 0.15 0.65], 'LineWidth', 1.8, 'DisplayName', 'Phase C (CH3, 240^\circ)');
xlabel('Electrical Angle (deg)'); ylabel('Normalized Phase Waveform');
title('(a) Ideal 120^\circ Electrical Phase Shift Reference');
xlim([0 720]); ylim([-1.25 1.38]);
legend('Location', 'northeast', 'FontSize', 8.8);

subplot(1,2,2); hold on; grid on;
bar(1:2, ang_meas, 0.42, 'FaceColor', C_blue, 'DisplayName', 'Measured Phase Shift');
yline(120, 'r--', 'LineWidth', 1.6, 'DisplayName', 'Theoretical (120.0^\circ)');
for k = 1:2
    text(k, ang_meas(k) + 3.5, sprintf('%.2f^\\circ', ang_meas(k)), ...
        'HorizontalAlignment', 'center', 'FontSize', 10, 'FontWeight', 'bold');
end
xticks(1:2); xticklabels({'CH1\rightarrowCH2 (2B)', 'CH2\rightarrowCH3 (2C)'});
ylabel('Measured Phase Shift (deg)');
title('(b) Measured Inter-Phase Angle from Scope');
xlim([0.4 2.65]); ylim([0 148]);
legend('Location', 'southeast', 'FontSize', 9.2);
saveFig(fig, fullfile(outDir, 'Fig3_3_BLDC_PhaseShift_120deg.png'));

fprintf('บันทึกกราฟ Lab 2.3 ครบ 3 รูปที่: %s\n', fullfile(pwd, outDir));

function fig = newLightFig(w, h)
    fig = figure('Position', [100 100 w h], 'Visible', 'off', 'Color', 'w');
    try theme(fig, 'light'); catch; end
    set(fig, 'DefaultAxesFontSize', 11, 'DefaultAxesColor', 'w', ...
             'DefaultAxesXColor', 'k', 'DefaultAxesYColor', 'k', ...
             'DefaultAxesLineWidth', 1.0, 'DefaultTextColor', 'k');
end

function saveFig(fig, filepath)
    exportgraphics(fig, filepath, 'Resolution', 300, 'BackgroundColor', 'white');
    close(fig);
end
