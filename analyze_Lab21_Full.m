%% ========================================================================
%  FRA271 LAB 2.1: BRUSHED DC MOTOR — FINAL PUBLICATION SCRIPT (v2)
%  Light Theme (White BG) + Fixed Contiguous Plateau + Clean Legends
%  Outputs: Fig1_1 to Fig1_12 (300 DPI) in Lab21_Figures/
% =========================================================================
clear; clc; close all;

%% 1. พารามิเตอร์จากการวัดจริง (Hardware Constants)
Vs              = 11.95;      % แรงดันไฟเลี้ยงมอเตอร์ (V)
Ra_multimeter   = 7.15;       % ความต้านทานอาร์มาเจอร์วัดด้วยมัลติมิเตอร์ (Ohm)
r_arm           = 0.12;       % ความยาวแขนวัดแรงบิด (m) = 120 mm
g               = 9.81;       % ความเร่งโน้มถ่วง (m/s^2)
Vref_ADC        = 3.3;        % แรงดันอ้างอิง ADC STM32 (V)
ADC_max         = 4095;       % ความละเอียด ADC 12-bit

% WCS1800 ร้อยสาย 1 รอบ, ไฟเลี้ยง 3.3V -> 66 * (3.3/5.0) = 43.56 mV/A
S_curr_mV_per_A = 43.56;
ADC_per_A       = (S_curr_mV_per_A / 1000) / Vref_ADC * ADC_max;

outDir = 'Lab21_Figures';
if ~exist(outDir, 'dir'), mkdir(outDir); end

% สีชุดมาตรฐานที่อ่านชัดบนพื้นขาว (Colorblind-friendly & Print-safe)
C_blue   = [0.00, 0.45, 0.74];
C_orange = [0.85, 0.33, 0.10];
C_gold   = [0.85, 0.60, 0.05];
C_purple = [0.49, 0.18, 0.56];
C_green  = [0.13, 0.58, 0.25];
cols5    = [C_blue; C_orange; C_gold; C_purple; C_green];

fprintf('==================================================================\n');
fprintf('  เริ่มประมวลผล LAB 2.1 (v2 Light Theme & Clean Plateaus) ...\n');
fprintf('==================================================================\n');

%% ========================================================================
%  PART 1: LOAD CELL CALIBRATION & CURRENT SENSOR SIGNAL CONDITIONING
% =========================================================================
masses_g  = [0, 971, 1990, 2981, 3979, 4982, 5977, 6915, 7900, 8928, 9878];
masses_kg = masses_g / 1000;
lc_trials = nan(numel(masses_g), 3);
i0_trials = nan(1, 3);

for m = 1:numel(masses_g)
    for tr = 1:3
        fn = sprintf('L21_LC_%dg_T%d.mat', masses_g(m), tr);
        [t, curr, lc, ~, ~] = loadL21(fn);
        idx = (t >= 1.0) & (t <= 9.5) & (lc > 10) & (curr > 100);
        lc_trials(m, tr) = mean(lc(idx));
        if masses_g(m) == 0
            i0_trials(tr) = mean(curr(idx));
        end
    end
end

lc_mean = mean(lc_trials, 2);
lc_sd   = std(lc_trials, 0, 2);
ADC_I_zero_global = mean(i0_trials);
ADC_I_zero_sd     = std(i0_trials);

p_lc = polyfit(masses_kg(:), lc_mean(:), 1);
slope_LC_ADC_per_kg = p_lc(1);
int_LC              = p_lc(2);
lc_fit              = polyval(p_lc, masses_kg(:));
R2_LC               = 1 - sum((lc_mean - lc_fit).^2) / sum((lc_mean - mean(lc_mean)).^2);
RMSE_LC_g           = sqrt(mean(((lc_mean - lc_fit) / slope_LC_ADC_per_kg * 1000).^2));

% --- รูปที่ 1.1: Load Cell Calibration ---
fig = newLightFig(820, 560);
subplot(3,1,[1 2]); hold on; grid on;
errorbar(masses_kg, lc_mean, lc_sd, 'o', 'Color', C_blue, ...
    'MarkerFaceColor', C_blue, 'MarkerSize', 6, 'CapSize', 6, 'LineWidth', 1.4, ...
    'DisplayName', 'Measured (Mean \pm SD, n = 3)');
plot(masses_kg, lc_fit, '-', 'Color', [0.85 0.1 0.1], 'LineWidth', 1.8, 'DisplayName', ...
    sprintf('Linear Fit: ADC = %.2f·m + %.2f (R^2 = %.5f)', slope_LC_ADC_per_kg, int_LC, R2_LC));
ylabel('Load Cell Output (ADC counts)');
title('Load Cell Calibration Curve (0 – 9.878 kg, R_5 = 100.6 \Omega)');
xlim([-0.3 10.3]); ylim([0 4100]);
legend('Location', 'northwest');

subplot(3,1,3); hold on; grid on;
res_g = (lc_mean - lc_fit) / slope_LC_ADC_per_kg * 1000;
stem(masses_kg, res_g, 'filled', 'Color', C_orange, 'LineWidth', 1.4);
yline(0, 'k--', 'LineWidth', 1.0);
xlabel('Reference Mass (kg)'); ylabel('Residual (g)');
title(sprintf('Calibration Error Residuals (RMSE = %.2f g)', RMSE_LC_g));
xlim([-0.3 10.3]); ylim([-135 135]);
saveFig(fig, fullfile(outDir, 'Fig1_1_LoadCell_Calibration.png'));

% --- รูปที่ 1.2: Signal Conditioning (Current Sensor) ---
[t_s100, curr_s100, ~, ~, pwm_s100] = loadL21('L21_Stall_100_T1.mat');
valid_s = (t_s100 >= 0.2) & (curr_s100 > 100);
t_p = t_s100(valid_s); c_raw = curr_s100(valid_s); p_raw = pwm_s100(valid_s);
c_zero_local = mean(c_raw(t_p < 2.5 & abs(p_raw) < 10));
if isnan(c_zero_local), c_zero_local = ADC_I_zero_global; end
I_conv = (c_raw - c_zero_local) / ADC_per_A;
I_filt = movmean(I_conv, 51);

fig = newLightFig(840, 540);
subplot(2,1,1); hold on; grid on;
plot(t_p, c_raw, 'Color', C_blue, 'LineWidth', 1.2, 'DisplayName', 'Raw ADC (PA1)');
yline(c_zero_local, 'r--', 'LineWidth', 1.4, 'DisplayName', ...
    sprintf('Zero-Current Baseline = %.1f ADC (%.3f V)', c_zero_local, c_zero_local/ADC_max*Vref_ADC));
ylabel('ADC Counts (12-bit)'); ylim([2680 3260]); xlim([0 9]);
title('Signal Conditioning Step 1: Raw ADC Reading from WCS1800 (Stall 100% T1)');
legend('Location', 'northeast');

subplot(2,1,2); hold on; grid on;
plot(t_p, I_conv, 'Color', [0.65 0.78 0.92], 'LineWidth', 0.9, 'DisplayName', 'Converted Current I (Raw)');
plot(t_p, I_filt, 'Color', [0.85 0.15 0.1], 'LineWidth', 1.8, 'DisplayName', 'Smoothed Current (50 ms MA)');
xlabel('Time (s)'); ylabel('Motor Current (A)'); ylim([-0.8 10.5]); xlim([0 9]);
title(sprintf('Signal Conditioning Step 2: Converted Current (WCS1800, S = %.2f mV/A @ 3.3 V)', S_curr_mV_per_A));
legend('Location', 'northeast');
saveFig(fig, fullfile(outDir, 'Fig1_2_Signal_Conditioning_Current.png'));

%% ========================================================================
%  PART 2: STALL TORQUE, Kt, NO-LOAD & MOTOR CHARACTERISTIC CURVES
% =========================================================================
stall_duties = 10:10:100;
tau_stall_tr = nan(numel(stall_duties), 3);
I_stall_tr   = nan(numel(stall_duties), 3);

for d = 1:numel(stall_duties)
    for tr = 1:3
        fn = sprintf('L21_Stall_%d_T%d.mat', stall_duties(d), tr);
        [t, curr, lc, ~, pwm] = loadL21(fn);
        valid = (t >= 0.2) & (curr > 100) & (lc > 10);
        max_pwm = max(abs(pwm(valid)));
        on_idx  = find(valid & (abs(pwm) > 0.5 * max_pwm));
        ss_on   = valid & (t >= t(on_idx(1)) + 0.6) & (t <= t(on_idx(end)) - 0.3);
        ss_off  = valid & (t >= 0.5) & (t <= t(on_idx(1)) - 0.2) & (abs(pwm) < 10);
        if sum(ss_off) < 50
            lc_base = mean(lc(valid & abs(pwm) < 10));
            i_base  = mean(curr(valid & abs(pwm) < 10));
        else
            lc_base = mean(lc(ss_off));
            i_base  = mean(curr(ss_off));
        end
        dLC = mean(lc(ss_on)) - lc_base;
        dI  = abs(mean(curr(ss_on)) - i_base);
        tau_stall_tr(d, tr) = (dLC / slope_LC_ADC_per_kg) * g * r_arm;
        I_stall_tr(d, tr)   = dI / ADC_per_A;
    end
end

tau_s_mean = mean(tau_stall_tr, 2); tau_s_sd = std(tau_stall_tr, 0, 2);
I_s_mean   = mean(I_stall_tr, 2);   I_s_sd   = std(I_stall_tr, 0, 2);

p_kt     = polyfit(I_s_mean, tau_s_mean, 1);
Kt_fit   = p_kt(1); tau_f0 = p_kt(2);
tau_pred = polyval(p_kt, I_s_mean);
R2_Kt    = 1 - sum((tau_s_mean - tau_pred).^2) / sum((tau_s_mean - mean(tau_s_mean)).^2);

w_nl_tr = nan(1, 3); I_nl_tr = nan(1, 3);
for tr = 1:3
    [t, curr, ~, w, pwm] = loadL21(sprintf('L21_NoLoad_T%d.mat', tr));
    ss = (t >= 1.5) & (t <= 4.5) & (curr > 100) & (abs(pwm) > 60000);
    w_nl_tr(tr) = mean(abs(w(ss)));
    I_nl_tr(tr) = abs(mean(curr(ss)) - ADC_I_zero_global) / ADC_per_A;
end
w0_12V = mean(w_nl_tr); I0_12V = mean(I_nl_tr);
tau_stall_12V = tau_s_mean(end); I_stall_12V = I_s_mean(end);
Ra_eff_stall  = Vs / I_stall_12V;
Ke_est        = (Vs - I0_12V * Ra_eff_stall) / w0_12V;

tau_vec = linspace(0, tau_stall_12V, 500);
w_vec   = w0_12V * (1 - tau_vec / tau_stall_12V);
I_vec   = I0_12V + (I_stall_12V - I0_12V) * (tau_vec / tau_stall_12V);
Pm_vec  = tau_vec .* w_vec;
Pe_vec  = Vs .* I_vec;
eff_vec = (Pm_vec ./ Pe_vec) * 100;

[eff_max, idx_emax] = max(eff_vec);
tau_emax = tau_vec(idx_emax); w_emax = w_vec(idx_emax);
I_emax   = I_vec(idx_emax);   Pm_emax = Pm_vec(idx_emax);
[Pm_max, ~] = max(Pm_vec);

% --- รูปที่ 1.3: Stall Torque vs Current (Kt) & vs Duty Cycle ---
fig = newLightFig(980, 430);
subplot(1,2,1); hold on; grid on;
errorbar(I_s_mean, tau_s_mean, tau_s_sd, tau_s_sd, I_s_sd, I_s_sd, 'o', ...
    'Color', C_blue, 'MarkerFaceColor', C_blue, 'LineWidth', 1.3, 'DisplayName', 'Measured (Mean \pm SD)');
I_line = linspace(0, max(I_s_mean)*1.05, 100);
plot(I_line, polyval(p_kt, I_line), 'r-', 'LineWidth', 1.8, ...
    'DisplayName', sprintf('Fit: \\tau = %.4f·I %+.4f (R^2 = %.4f)', Kt_fit, tau_f0, R2_Kt));
xlabel('Stall Current, I_{stall} (A)'); ylabel('Stall Torque, \tau_{stall} (N·m)');
title('(a) Determination of Torque Constant (K_t)');
xlim([0 9.0]); ylim([-0.018 0.105]);
legend('Location', 'southeast');

subplot(1,2,2); hold on; grid on;
errorbar(stall_duties, tau_s_mean, tau_s_sd, 's-', 'Color', C_orange, ...
    'MarkerFaceColor', C_orange, 'CapSize', 6, 'LineWidth', 1.6, 'DisplayName', 'Stall Torque (Mean \pm SD)');
xlabel('PWM Duty Cycle (%)'); ylabel('Stall Torque, \tau_{stall} (N·m)');
title(sprintf('(b) Stall Torque vs Duty Cycle (V_s = %.2f V)', Vs));
xlim([0 105]); ylim([-0.005 0.105]);
legend('Location', 'northwest');
saveFig(fig, fullfile(outDir, 'Fig1_3_StallTorque_and_Kt.png'));

% --- รูปที่ 1.4: Motor Characteristic Curves @ 12V ---
fig = newLightFig(880, 650);
subplot(2,1,1);
yyaxis left;
p1 = plot(tau_vec, w_vec, '-', 'Color', C_blue, 'LineWidth', 2.0); hold on;
p2 = plot(tau_emax, w_emax, 'o', 'Color', C_blue, 'MarkerFaceColor', C_blue, 'MarkerSize', 7);
ylabel('Angular Velocity, \omega (rad/s)'); ylim([0, w0_12V*1.15]);
ax = gca; ax.YColor = C_blue;

yyaxis right;
p3 = plot(tau_vec, I_vec, '-', 'Color', [0.82 0.12 0.12], 'LineWidth', 2.0); hold on;
p4 = plot(tau_emax, I_emax, 'o', 'Color', [0.82 0.12 0.12], 'MarkerFaceColor', [0.82 0.12 0.12], 'MarkerSize', 7);
ylabel('Armature Current, I (A)'); ylim([0, I_stall_12V*1.15]);
ax.YColor = [0.82 0.12 0.12];
grid on;
p5 = xline(tau_emax, 'k--', 'LineWidth', 1.3);
title(sprintf('DC Motor Characteristic Curves at V_s = %.2f V (Speed & Current vs Torque)', Vs));
legend([p1 p2 p3 p4 p5], {'\omega(\tau)', '\omega @ \eta_{max}', 'I(\tau)', 'I @ \eta_{max}', 'Max Efficiency Point'}, ...
    'Location', 'north', 'NumColumns', 2);

subplot(2,1,2);
yyaxis left;
q1 = plot(tau_vec, Pm_vec, '-', 'Color', C_green, 'LineWidth', 2.0); hold on;
plot(tau_emax, Pm_emax, 'o', 'Color', C_green, 'MarkerFaceColor', C_green, 'MarkerSize', 7);
ylabel('Mechanical Power, P_{mech} (W)'); ylim([0, Pm_max*1.32]);
ax = gca; ax.YColor = C_green;

yyaxis right;
q2 = plot(tau_vec, eff_vec, '-', 'Color', C_purple, 'LineWidth', 2.0); hold on;
q3 = plot(tau_emax, eff_max, 'p', 'Color', C_purple, 'MarkerFaceColor', [1 0.85 0.1], 'MarkerSize', 13, 'LineWidth', 1.4);
ylabel('Efficiency, \eta (%)'); ylim([0, eff_max*1.35]);
ax.YColor = C_purple;
grid on; xline(tau_emax, 'k--', 'LineWidth', 1.3);
text(tau_emax + tau_stall_12V*0.03, eff_max*1.12, ...
    sprintf('\\eta_{max} = %.2f%% | \\tau = %.4f N·m\n\\omega = %.1f rad/s | I = %.2f A | P_{out} = %.2f W', ...
    eff_max, tau_emax, w_emax, I_emax, Pm_emax), ...
    'FontSize', 9.5, 'Color', 'k', 'BackgroundColor', [1 1 0.96], 'EdgeColor', [0.3 0.3 0.3], 'Margin', 4);
xlabel('Load Torque, \tau (N·m)');
title('Mechanical Power & Efficiency vs Torque (Max Efficiency Highlighted)');
legend([q1 q2 q3], {'Mechanical Power P_{mech}(\tau)', 'Efficiency \eta(\tau)', 'Max Efficiency Point (\eta_{max})'}, ...
    'Location', 'northeast');
saveFig(fig, fullfile(outDir, 'Fig1_4_Motor_Characteristics_12V.png'));

%% ========================================================================
%  PART 3: PWM FREQUENCY & DUTY CYCLE VS SPEED, CURRENT, EFFICIENCY
% =========================================================================
pwm_freqs = [100, 500, 1000, 5000, 10000];
duty_bins = 0:10:100;
nF = numel(pwm_freqs); nD = numel(duty_bins);

pwm_w_mean   = nan(nF, nD); pwm_w_sd   = nan(nF, nD);
pwm_I_mean   = nan(nF, nD); pwm_I_sd   = nan(nF, nD);
pwm_eff_mean = nan(nF, nD); pwm_eff_sd = nan(nF, nD);
fft_pwm_seg  = cell(nF, 1);

for fi = 1:nF
    w_tr_mat = nan(nD, 3); I_tr_mat = nan(nD, 3); E_tr_mat = nan(nD, 3);
    for tr = 1:3
        [t, curr, ~, w, pwm] = loadL21(sprintf('L21_PWM_%dHz_T%d.mat', pwm_freqs(fi), tr));
        valid = (t >= 0.2) & (curr > 100);
        duty_pct = abs(pwm) / 65535 * 100;
        
        seg0 = getFirstPlateau(valid & (duty_pct < 0.5));
        if numel(seg0) >= 100
            i_base_f = mean(curr(seg0));
        else
            i_base_f = ADC_I_zero_global;
        end
        
        for di = 1:nD
            D = duty_bins(di);
            seg = getFirstPlateau(valid & abs(duty_pct - D) <= 1.5);
            if numel(seg) >= 100
                w_val = mean(abs(w(seg)));
                I_val = abs(mean(curr(seg)) - i_base_f) / ADC_per_A;
                w_tr_mat(di, tr) = w_val;
                I_tr_mat(di, tr) = I_val;
                if D > 0 && w_val > 1.0
                    E_tr_mat(di, tr) = min((Ke_est * w_val) / ((D/100)*Vs) * 100, 100);
                else
                    E_tr_mat(di, tr) = 0;
                end
                if tr == 1 && D == 50
                    fft_pwm_seg{fi} = abs(w(seg));
                end
            end
        end
    end
    pwm_w_mean(fi, :)   = mean(w_tr_mat, 2, 'omitnan'); pwm_w_sd(fi, :)   = std(w_tr_mat, 0, 2, 'omitnan');
    pwm_I_mean(fi, :)   = mean(I_tr_mat, 2, 'omitnan'); pwm_I_sd(fi, :)   = std(I_tr_mat, 0, 2, 'omitnan');
    pwm_eff_mean(fi, :) = mean(E_tr_mat, 2, 'omitnan'); pwm_eff_sd(fi, :) = std(E_tr_mat, 0, 2, 'omitnan');
end

% --- รูปที่ 1.5: Speed-Torque Multi-PWM ---
sel_D = [20, 40, 60, 80, 100];
fig = newLightFig(800, 480); hold on; grid on;
for k = 1:numel(sel_D)
    D = sel_D(k);
    ts_k = tau_s_mean(stall_duties == D);
    w0_k = pwm_w_mean(end, duty_bins == D);
    plot([0, ts_k], [w0_k, 0], '-o', 'Color', cols5(k,:), 'LineWidth', 2.0, ...
        'MarkerFaceColor', cols5(k,:), 'DisplayName', ...
        sprintf('Duty %d%% (V_{eff}=%.2f V, \\omega_0=%.1f rad/s, \\tau_s=%.4f N·m)', D, Vs*D/100, w0_k, ts_k));
end
xlabel('Load Torque, \tau (N·m)'); ylabel('Angular Velocity, \omega (rad/s)');
title('Speed–Torque Characteristic Curves at Different PWM Duty Cycles (f_{PWM} = 10 kHz)');
xlim([0 0.095]); ylim([0 245]); legend('Location', 'northeast');
saveFig(fig, fullfile(outDir, 'Fig1_5_Speed_Torque_MultiPWM.png'));

% --- รูปที่ 1.6: PWM Freq & Duty vs Speed ---
markers = {'o-','s-','^-','d-','v-'};
fig = newLightFig(820, 480); hold on; grid on;
patch([0 15 15 0], [0 0 245 245], [0.92 0.92 0.92], 'EdgeColor', 'none', 'FaceAlpha', 0.6, 'DisplayName', 'Deadzone Region (\approx 0–15%)');
for fi = 1:nF
    errorbar(duty_bins, pwm_w_mean(fi,:), pwm_w_sd(fi,:), markers{fi}, ...
        'Color', cols5(fi,:), 'LineWidth', 1.6, 'CapSize', 4, 'DisplayName', sprintf('%d Hz', pwm_freqs(fi)));
end
xlabel('PWM Duty Cycle (%)'); ylabel('Angular Velocity, \omega (rad/s)');
title('Effect of PWM Frequency and Duty Cycle on Motor Speed (Mean \pm SD, n = 3)');
xlim([0 103]); ylim([0 245]); legend('Location', 'northwest');
saveFig(fig, fullfile(outDir, 'Fig1_6_PWM_Freq_Duty_Speed.png'));

% --- รูปที่ 1.7: PWM Freq & Duty vs Current ---
fig = newLightFig(820, 480); hold on; grid on;
for fi = 1:nF
    errorbar(duty_bins, pwm_I_mean(fi,:), pwm_I_sd(fi,:), markers{fi}, ...
        'Color', cols5(fi,:), 'LineWidth', 1.6, 'CapSize', 4, 'DisplayName', sprintf('%d Hz', pwm_freqs(fi)));
end
xlabel('PWM Duty Cycle (%)'); ylabel('No-Load Armature Current, I (A)');
title('Effect of PWM Frequency and Duty Cycle on Armature Current (Mean \pm SD, n = 3)');
xlim([0 103]); ylim([0 1.25]); legend('Location', 'northwest');
saveFig(fig, fullfile(outDir, 'Fig1_7_PWM_Freq_Duty_Current.png'));

% --- รูปที่ 1.8: PWM Freq & Duty vs Efficiency ---
fig = newLightFig(820, 480); hold on; grid on;
for fi = 1:nF
    errorbar(duty_bins(2:end), pwm_eff_mean(fi,2:end), pwm_eff_sd(fi,2:end), markers{fi}, ...
        'Color', cols5(fi,:), 'LineWidth', 1.6, 'CapSize', 4, 'DisplayName', sprintf('%d Hz', pwm_freqs(fi)));
end
xlabel('PWM Duty Cycle (%)'); ylabel('Back-EMF Conversion Efficiency, \eta_{em} (%)');
title('Effect of PWM Frequency and Duty Cycle on Motor Efficiency (Mean \pm SD, n = 3)');
xlim([8 103]); ylim([0 100]); legend('Location', 'southeast');
saveFig(fig, fullfile(outDir, 'Fig1_8_PWM_Freq_Duty_Efficiency.png'));

%% ========================================================================
%  PART 4: FFT ANALYSIS & LOW-PASS FILTER + BODE PLOT
% =========================================================================
fs = 1000;
[t50, ~, ~, w50, ~] = loadL21('L21_FFT_50_T1.mat');
[t80, ~, ~, w80, ~] = loadL21('L21_FFT_80_T1.mat');
t50_s = t50(t50 >= 2.0 & t50 <= 9.5); w50_s = abs(w50(t50 >= 2.0 & t50 <= 9.5));
t80_s = t80(t80 >= 2.0 & t80 <= 9.5); w80_s = abs(w80(t80 >= 2.0 & t80 <= 9.5));
[f50, P50] = calcFFT(w50_s, fs);
[f80, P80] = calcFFT(w80_s, fs);

% --- รูปที่ 1.9: FFT Spectrum ---
fig = newLightFig(900, 600);
subplot(2,1,1); hold on; grid on;
for fi = 1:nF
    seg = fft_pwm_seg{fi};
    if numel(seg) > 128
        [ff, PP] = calcFFT(seg, fs);
        plot(ff, PP, 'Color', cols5(fi,:), 'LineWidth', 1.4, 'DisplayName', sprintf('PWM %d Hz (50%% Duty)', pwm_freqs(fi)));
    end
end
xlim([0 250]); ylim([0 16]); xlabel('Frequency (Hz)'); ylabel('Amplitude (rad/s)');
title('(a) Single-Sided FFT of Motor Speed Across 5 PWM Frequencies (50% Duty)');
legend('Location', 'northeast');

subplot(2,1,2); hold on; grid on;
plot(f50, P50, 'Color', C_blue, 'LineWidth', 1.4, 'DisplayName', sprintf('Duty 50%% (\\omega_{avg}=%.1f rad/s, f_{rot}=%.1f Hz)', mean(w50_s), mean(w50_s)/(2*pi)));
plot(f80, P80, 'Color', [0.85 0.15 0.1], 'LineWidth', 1.4, 'DisplayName', sprintf('Duty 80%% (\\omega_{avg}=%.1f rad/s, f_{rot}=%.1f Hz)', mean(w80_s), mean(w80_s)/(2*pi)));
xline(5, 'k--', 'LineWidth', 1.5, 'DisplayName', 'Selected LPF Cutoff f_c = 5.0 Hz');
xlim([0 250]); ylim([0 4.5]); xlabel('Frequency (Hz)'); ylabel('Amplitude (rad/s)');
title('(b) FFT Spectrum at Constant 50% and 80% Duty Cycle (f_s = 1000 Hz)');
legend('Location', 'northeast');
saveFig(fig, fullfile(outDir, 'Fig1_9_FFT_Speed_Spectrum.png'));

% Low-Pass Filter Design (fc = 5 Hz)
fc = 5.0; wc = 2*pi*fc; K = tan(pi*fc/fs);
b1 = [K, K] / (1 + K);
a1 = [1, (K - 1) / (1 + K)];
norm2 = 1 / (1 + sqrt(2)*K + K^2);
b2 = [K^2, 2*K^2, K^2] * norm2;
a2 = [1, 2*(K^2 - 1)*norm2, (1 - sqrt(2)*K + K^2)*norm2];

f_bode = logspace(-1, log10(500), 600); w_bode = 2*pi*f_bode;
H1 = 1 ./ (1 + 1j*(w_bode/wc));
H2 = 1 ./ (1 - (w_bode/wc).^2 + 1j*sqrt(2)*(w_bode/wc));

% --- รูปที่ 1.10: Bode Plot ---
fig = newLightFig(840, 560);
subplot(2,1,1);
semilogx(f_bode, 20*log10(abs(H1)), '--', 'Color', C_blue, 'LineWidth', 1.7, 'DisplayName', '1st-Order LPF (-20 dB/dec)'); hold on;
semilogx(f_bode, 20*log10(abs(H2)), '-',  'Color', [0.85 0.12 0.12], 'LineWidth', 2.0, 'DisplayName', '2nd-Order Butterworth LPF (-40 dB/dec)');
xline(fc, 'k:', 'LineWidth', 1.4, 'DisplayName', sprintf('Cutoff f_c = %.1f Hz (-3 dB)', fc));
yline(-3, 'k:', 'LineWidth', 1.0, 'HandleVisibility', 'off');
grid on; ylabel('Magnitude (dB)'); ylim([-80 5]);
title(sprintf('Bode Plot of Designed Low-Pass Filters (f_c = %.1f Hz, f_s = %d Hz)', fc, fs));
legend('Location', 'southwest');

subplot(2,1,2);
semilogx(f_bode, rad2deg(unwrap(angle(H1))), '--', 'Color', C_blue, 'LineWidth', 1.7, 'DisplayName', '1st-Order Phase'); hold on;
semilogx(f_bode, rad2deg(unwrap(angle(H2))), '-',  'Color', [0.85 0.12 0.12], 'LineWidth', 2.0, 'DisplayName', '2nd-Order Butterworth Phase');
xline(fc, 'k:', 'LineWidth', 1.4, 'HandleVisibility', 'off');
grid on; xlabel('Frequency (Hz)'); ylabel('Phase (deg)'); ylim([-190 10]);
legend('Location', 'southwest');
saveFig(fig, fullfile(outDir, 'Fig1_10_LPF_BodePlot.png'));

% Apply Filters
w80_f1 = filter(b1, a1, w80_s - w80_s(1)) + w80_s(1);
w80_f2 = filter(b2, a2, w80_s - w80_s(1)) + w80_s(1);
m_ss   = (t80_s >= 3.0);
sd_raw = std(w80_s(m_ss)); sd_f1 = std(w80_f1(m_ss)); sd_f2 = std(w80_f2(m_ss));

[t_nl, ~, ~, w_nl, ~] = loadL21('L21_NoLoad_T1.mat');
w_nl_abs = abs(w_nl);
w_nl_f1  = filter(b1, a1, w_nl_abs);
w_nl_f2  = filter(b2, a2, w_nl_abs);

% --- รูปที่ 1.11: Time-Domain Filter Comparison ---
fig = newLightFig(880, 580);
subplot(2,1,1); hold on; grid on;
plot(t80_s(m_ss), w80_s(m_ss),  'Color', [0.68 0.78 0.90], 'LineWidth', 0.9, 'DisplayName', sprintf('Raw Speed (SD = %.3f rad/s)', sd_raw));
plot(t80_s(m_ss), w80_f1(m_ss), '--', 'Color', C_blue, 'LineWidth', 1.6, 'DisplayName', sprintf('1st-Order LPF (SD = %.3f rad/s, -%.1f%%)', sd_f1, (1-sd_f1/sd_raw)*100));
plot(t80_s(m_ss), w80_f2(m_ss), '-',  'Color', [0.85 0.12 0.12], 'LineWidth', 1.9, 'DisplayName', sprintf('2nd-Order Butterworth (SD = %.3f rad/s, -%.1f%%)', sd_f2, (1-sd_f2/sd_raw)*100));
xlim([3.0 5.0]); ylim([164 190]); xlabel('Time (s)'); ylabel('Angular Velocity (rad/s)');
title('(a) Steady-State Noise Attenuation at 80% Duty Cycle (Zoom 3.0 – 5.0 s)');
legend('Location', 'northeast');

subplot(2,1,2); hold on; grid on;
plot(t_nl, w_nl_abs, 'Color', [0.68 0.78 0.90], 'LineWidth', 1.0, 'DisplayName', 'Raw Step Response');
plot(t_nl, w_nl_f1,  '--', 'Color', C_blue, 'LineWidth', 1.6, 'DisplayName', '1st-Order LPF');
plot(t_nl, w_nl_f2,  '-',  'Color', [0.85 0.12 0.12], 'LineWidth', 1.9, 'DisplayName', '2nd-Order Butterworth');
xlim([0 1.2]); ylim([0 255]); xlabel('Time (s)'); ylabel('Angular Velocity (rad/s)');
title('(b) Dynamic Step Response & Phase Lag Comparison (No-Load Startup)');
legend('Location', 'southeast');
saveFig(fig, fullfile(outDir, 'Fig1_11_LPF_TimeDomain_Comparison.png'));

%% ========================================================================
%  PART 5: SIGN-MAGNITUDE VS LOCKED ANTI-PHASE (CLEAN CONTIGUOUS PLATEAUS)
% =========================================================================
lap_w_tr = nan(nD, 3); lap_I_tr = nan(nD, 3); lap_Isd_tr = nan(nD, 3);
sm_Isd_tr = nan(nD, 3);

for tr = 1:3
    [t, curr, ~, w, pwm] = loadL21(sprintf('L21_LAP_10000Hz_T%d.mat', tr));
    valid = (t >= 0.2) & (curr > 100);
    eff_cmd = (abs(pwm) / 65535 * 100 - 50) * 2;
    for di = 1:nD
        seg = getFirstPlateau(valid & abs(eff_cmd - duty_bins(di)) <= 2.0);
        if numel(seg) >= 100
            lap_w_tr(di, tr)   = mean(abs(w(seg)));
            I_seg              = (curr(seg) - ADC_I_zero_global) / ADC_per_A;
            lap_I_tr(di, tr)   = abs(mean(I_seg));
            lap_Isd_tr(di, tr) = std(I_seg);
        end
    end
    
    [ts, currs, ~, ~, pwms] = loadL21(sprintf('L21_PWM_10000Hz_T%d.mat', tr));
    valids = (ts >= 0.2) & (currs > 100);
    dutys  = abs(pwms) / 65535 * 100;
    for di = 1:nD
        seg = getFirstPlateau(valids & abs(dutys - duty_bins(di)) <= 1.5);
        if numel(seg) >= 100
            I_seg = (currs(seg) - ADC_I_zero_global) / ADC_per_A;
            sm_Isd_tr(di, tr) = std(I_seg);
        end
    end
end

lap_w_mean   = mean(lap_w_tr, 2, 'omitnan');   lap_w_sd   = std(lap_w_tr, 0, 2, 'omitnan');
lap_I_mean   = mean(lap_I_tr, 2, 'omitnan');   lap_I_sd   = std(lap_I_tr, 0, 2, 'omitnan');
lap_rip_mean = mean(lap_Isd_tr, 2, 'omitnan'); sm_rip_mean = mean(sm_Isd_tr, 2, 'omitnan');
sm_w_mean    = pwm_w_mean(end, :)';            sm_w_sd    = pwm_w_sd(end, :)';
sm_I_mean    = pwm_I_mean(end, :)';            sm_I_sd    = pwm_I_sd(end, :)';

% --- รูปที่ 1.12: Sign-Magnitude vs Locked Anti-Phase ---
fig = newLightFig(1020, 450);
subplot(1,2,1); hold on; grid on;
errorbar(duty_bins, sm_w_mean,  sm_w_sd,  'o-', 'Color', C_blue,   'LineWidth', 1.8, 'CapSize', 4, 'DisplayName', 'Sign-Magnitude (10 kHz)');
errorbar(duty_bins, lap_w_mean, lap_w_sd, 's-', 'Color', C_orange, 'LineWidth', 1.8, 'CapSize', 4, 'DisplayName', 'Locked Anti-Phase (10 kHz)');
xlabel('Effective Speed Command (%)'); ylabel('Angular Velocity, \omega (rad/s)');
title('(a) Speed Response & Deadzone (10 kHz)');
xlim([0 103]); ylim([0 248]); legend('Location', 'northwest');

subplot(1,2,2); hold on; grid on;
errorbar(duty_bins, sm_I_mean,  sm_I_sd,  'o-', 'Color', C_blue,   'LineWidth', 1.8, 'CapSize', 4, 'DisplayName', 'Sign-Magnitude Mean I');
errorbar(duty_bins, lap_I_mean, lap_I_sd, 's-', 'Color', C_orange, 'LineWidth', 1.8, 'CapSize', 4, 'DisplayName', 'Locked Anti-Phase Mean I');
plot(duty_bins, sm_rip_mean,  '--', 'Color', C_blue,   'LineWidth', 1.4, 'DisplayName', 'Sign-Magnitude I_{ripple} (SD)');
plot(duty_bins, lap_rip_mean, '--', 'Color', C_orange, 'LineWidth', 1.4, 'DisplayName', 'Locked Anti-Phase I_{ripple} (SD)');
xlabel('Effective Speed Command (%)'); ylabel('Armature Current (A)');
title('(b) Current Draw & Ripple Comparison');
xlim([0 103]); ylim([0 1.38]); legend('Location', 'northwest');
saveFig(fig, fullfile(outDir, 'Fig1_12_SignMag_vs_LAP.png'));

fprintf('\n==================================================================\n');
fprintf('  อัปเดตรูปพื้นขาวครบ 12 รูปเรียบร้อย: %s\n', fullfile(pwd, outDir));
fprintf('==================================================================\n');

%% ===================== HELPER FUNCTIONS =================================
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

function seg = getFirstPlateau(mask)
    idx = find(mask);
    if numel(idx) < 200, seg = []; return; end
    splits = [0; find(diff(idx) > 20); numel(idx)];
    best_seg = [];
    for k = 1:numel(splits)-1
        block = idx(splits(k)+1 : splits(k+1));
        if numel(block) >= 400
            best_seg = block;
            break;
        end
    end
    if isempty(best_seg)
        [~, bi] = max(diff(splits));
        best_seg = idx(splits(bi)+1 : splits(bi+1));
    end
    n = numel(best_seg);
    seg = best_seg(round(0.35*n)+1 : round(0.85*n));
end

function [t, curr, lc, w, pwm] = loadL21(filename)
    S = load(filename, 'out');
    ds = S.out.logsout;
    curr = []; lc = []; w = []; pwm = []; t = [];
    for i = 1:ds.numElements
        el = ds.getElement(i);
        nm = lower(el.Name);
        v  = el.Values;
        if isempty(t), t = double(v.Time(:)); end
        d = double(v.Data(:));
        if contains(nm, 'current') || contains(nm, 'pa1'), curr = d;
        elseif contains(nm, 'load') || contains(nm, 'pa0'), lc = d;
        elseif contains(nm, 'vel') || contains(nm, 'speed'), w = d;
        elseif contains(nm, 'pwm'), pwm = d;
        end
    end
end

function [f, P1] = calcFFT(x, fs)
    x = x(:) - mean(x);
    N = numel(x);
    n = (0:N-1)';
    win = 0.5 * (1 - cos(2*pi*n/(N-1)));
    Y = fft(x .* win);
    P2 = abs(Y / sum(win));
    P1 = P2(1:floor(N/2)+1);
    P1(2:end-1) = 2 * P1(2:end-1);
    f = fs * (0:floor(N/2))' / N;
end
