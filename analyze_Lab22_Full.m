%% ========================================================================
%  FRA271 LAB 2.2: STEPPER MOTOR — FILTERED VALID-TRIAL ANALYSIS (v2)
%  คัดกรองรอบ Startup-Stall ออกอย่างโปร่งใส (แสดง n รายจุด) | Light Theme
%  Outputs: Fig2_1 to Fig2_6 (300 DPI) in Lab22_Figures/
% =========================================================================
clear; clc; close all;

%% 1. พารามิเตอร์ฮาร์ดแวร์จริง
Vref_actual = 0.39;   % V (ปรับจริงบน DRV8825)
Imax_actual = 0.78;   % A (Imax = 2 * Vref)
fs          = 1000;   % Hz (Ts = 0.001 s)

modeKeys   = {'Full', 'Half', '1_4', '1_8', '1_16', '1_32'};
modeLabels = {'Full Step (200)', 'Half Step (400)', '1/4 Step (800)', ...
              '1/8 Step (1600)', '1/16 Step (3200)', '1/32 Step (6400)'};
modeShort  = {'Full', 'Half', '1/4', '1/8', '1/16', '1/32'};
SPR_list   = [200, 400, 800, 1600, 3200, 6400];
nM         = numel(modeKeys);

rps_sweep  = [0.25, 0.5, 1.0, 1.5, 2.0, 3.0, 4.0, 5.0];
rps_jump   = [0.5, 1.0, 1.5, 2.0, 3.0, 4.0, 5.0, 6.0, 8.0];
accelModes = 1:4; % Full, Half, 1/4, 1/8
accels_val = [1.0, 3.0, 10.0, 25.0, 50.0];
accels_str = {'1p0', '3p0', '10p0', '25p0', '50p0'};

outDir = 'Lab22_Figures';
if ~exist(outDir, 'dir'), mkdir(outDir); end

cols6 = [ ...
    0.00, 0.45, 0.74;  % Full
    0.85, 0.33, 0.10;  % Half
    0.85, 0.60, 0.05;  % 1/4
    0.49, 0.18, 0.56;  % 1/8
    0.13, 0.58, 0.25;  % 1/16
    0.10, 0.65, 0.75]; % 1/32
markers6 = {'o-','s-','^-','d-','v-','p-'};

fprintf('==================================================================\n');
fprintf('  เริ่มประมวลผล LAB 2.2 (v2 Filtered Valid Trials) | Imax = %.2f A\n', Imax_actual);
fprintf('==================================================================\n');

%% ========================================================================
%  PART 1: FREQUENCY SWEEP (ALL 6 MODES, n = 3) -> Fig 2.1
% =========================================================================
nSw = numel(rps_sweep);
sw_f_mean = nan(nM, nSw);
sw_w_mean = nan(nM, nSw); sw_w_sd = nan(nM, nSw);

rip2_tr = nan(nM, 3); rip4_tr = nan(nM, 3);
w2_tr   = nan(nM, 3); w4_tr   = nan(nM, 3);
trace2  = cell(nM, 1); trace4 = cell(nM, 1);

for m = 1:nM
    SPR = SPR_list(m);
    w_tr = nan(nSw, 3); f_tr = nan(nSw, 3);
    for tr = 1:3
        [t, w, f_echo] = loadL22(sprintf('L22_Sweep_%s_T%d.mat', modeKeys{m}, tr));
        if sum(w) < 0, w = -w; end
        valid = (t >= 0.1);
        for s = 1:nSw
            f_target = rps_sweep(s) * SPR;
            tol = max(5, 0.03 * f_target);
            seg = getPlateau(valid & abs(f_echo - f_target) <= tol);
            if numel(seg) >= 100
                f_tr(s, tr) = mean(f_echo(seg));
                w_tr(s, tr) = mean(w(seg));
                if s == 5
                    w2_tr(m, tr)   = mean(w(seg));
                    rip2_tr(m, tr) = std(w(seg));
                    if isempty(trace2{m}) || (mean(w(seg)) > 10 && numel(seg) > numel(trace2{m}))
                        trace2{m} = w(seg);
                    end
                elseif s == 7
                    w4_tr(m, tr)   = mean(w(seg));
                    rip4_tr(m, tr) = std(w(seg));
                    if isempty(trace4{m}) || (mean(w(seg)) > 18 && numel(seg) > numel(trace4{m}))
                        trace4{m} = w(seg);
                    end
                end
            end
        end
    end
    sw_f_mean(m, :) = mean(f_tr, 2, 'omitnan');
    sw_w_mean(m, :) = mean(w_tr, 2, 'omitnan');
    sw_w_sd(m, :)   = std(w_tr, 0, 2, 'omitnan');
end

% --- รูปที่ 2.1: Speed vs Pulse Frequency & Tracking Linearity ---
fig = newLightFig(1040, 460);
subplot(1,2,1); hold on; grid on;
for m = 1:nM
    f_th = logspace(log10(min(sw_f_mean(m,:))*0.8), log10(max(sw_f_mean(m,:))*1.05), 100);
    plot(f_th, 2*pi*f_th / SPR_list(m), '--', 'Color', cols6(m,:)*0.72 + 0.28, 'LineWidth', 1.1, 'HandleVisibility', 'off');
    errorbar(sw_f_mean(m,:), sw_w_mean(m,:), sw_w_sd(m,:), markers6{m}, ...
        'Color', cols6(m,:), 'MarkerFaceColor', cols6(m,:), 'MarkerSize', 5, ...
        'LineWidth', 1.5, 'CapSize', 4, 'DisplayName', modeLabels{m});
end
set(gca, 'XScale', 'log');
xlabel('Step Pulse Frequency, f (Hz) [Log Scale]');
ylabel('Angular Velocity, \omega (rad/s)');
title('(a) Angular Velocity vs Pulse Frequency (Dashed = Theory)');
xlim([30 50000]); ylim([0 36]);
legend('Location', 'northwest', 'FontSize', 9.5);

subplot(1,2,2); hold on; grid on;
plot([0 5.5], [0 5.5]*2*pi, 'k--', 'LineWidth', 1.4, 'DisplayName', 'Ideal 1:1 (\omega = 2\pi \cdot RPS)');
for m = 1:nM
    errorbar(rps_sweep, sw_w_mean(m,:), sw_w_sd(m,:), markers6{m}, ...
        'Color', cols6(m,:), 'MarkerSize', 5, 'LineWidth', 1.5, 'CapSize', 4, ...
        'DisplayName', modeShort{m});
end
xlabel('Commanded Speed (RPS)');
ylabel('Measured Angular Velocity, \omega (rad/s)');
title('(b) Speed Tracking Linearity Across 6 Drive Modes (n = 3)');
xlim([0 5.3]); ylim([0 36]);
legend('Location', 'northwest', 'NumColumns', 2, 'FontSize', 9.5);
saveFig(fig, fullfile(outDir, 'Fig2_1_Freq_vs_Speed_AllModes.png'));

%% ========================================================================
%  PART 2: SMOOTHNESS & VELOCITY RIPPLE (ALL 6 MODES AT 2.0 & 4.0 RPS)
% =========================================================================
rip2_m = nan(nM,1); rip2_sd = nan(nM,1); n2_ok = zeros(nM,1);
rip4_m = nan(nM,1); rip4_sd = nan(nM,1); n4_ok = zeros(nM,1);
for m = 1:nM
    ok2 = w2_tr(m,:) >= 7.0;
    ok4 = w4_tr(m,:) >= 15.0;
    n2_ok(m) = sum(ok2); n4_ok(m) = sum(ok4);
    if n2_ok(m) > 0, rip2_m(m) = mean(rip2_tr(m, ok2)); rip2_sd(m) = std(rip2_tr(m, ok2)); end
    if n4_ok(m) > 0, rip4_m(m) = mean(rip4_tr(m, ok4)); rip4_sd(m) = std(rip4_tr(m, ok4)); end
end

% --- รูปที่ 2.2: Stacked Time-Domain Smoothness ---
minLen2 = min(cellfun(@numel, trace2));
minLen4 = min(cellfun(@numel, trace4));
winN2 = min(800, minLen2); t_w2 = (0:winN2-1)/fs;
winN4 = min(800, minLen4); t_w4 = (0:winN4-1)/fs;

fig = newLightFig(1060, 560);
subplot(1,2,1); hold on; grid on;
gap2 = 9.0;
for m = 1:nM
    trc = trace2{m}(1:winN2);
    dw  = trc - mean(trc);
    yoff = (nM - m) * gap2;
    yline(yoff, ':', 'Color', [0.75 0.75 0.75], 'LineWidth', 0.8);
    plot(t_w2, dw + yoff, 'Color', cols6(m,:), 'LineWidth', 1.15);
    text(t_w2(end) + 0.02, yoff, sprintf('%s\nSD=%.2f', modeShort{m}, rip2_m(m)), ...
        'FontSize', 9, 'Color', cols6(m,:), 'FontWeight', 'bold', 'VerticalAlignment', 'middle');
end
xlabel('Time Window (s)'); ylabel('Velocity Fluctuation, \Delta\omega (rad/s) [Offset]');
title('(a) Motion Smoothness at 2.0 RPS (12.57 rad/s)');
xlim([0 t_w2(end)*1.24]); ylim([-6.5 (nM-1)*gap2 + 6.5]);
yticks((0:nM-1)*gap2); yticklabels(fliplr(modeShort));

subplot(1,2,2); hold on; grid on;
gap4 = 9.0;
for m = 1:nM
    trc = trace4{m}(1:winN4);
    dw  = trc - mean(trc);
    yoff = (nM - m) * gap4;
    yline(yoff, ':', 'Color', [0.75 0.75 0.75], 'LineWidth', 0.8);
    plot(t_w4, dw + yoff, 'Color', cols6(m,:), 'LineWidth', 1.15);
    text(t_w4(end) + 0.02, yoff, sprintf('%s\nSD=%.2f', modeShort{m}, rip4_m(m)), ...
        'FontSize', 9, 'Color', cols6(m,:), 'FontWeight', 'bold', 'VerticalAlignment', 'middle');
end
xlabel('Time Window (s)'); ylabel('Velocity Fluctuation, \Delta\omega (rad/s) [Offset]');
title('(b) Motion Smoothness at 4.0 RPS (25.13 rad/s)');
xlim([0 t_w4(end)*1.24]); ylim([-6.5 (nM-1)*gap4 + 6.5]);
yticks((0:nM-1)*gap4); yticklabels(fliplr(modeShort));
saveFig(fig, fullfile(outDir, 'Fig2_2_Smoothness_TimeDomain.png'));

% --- รูปที่ 2.3: Ripple Bar Chart & FFT Spectrum at 2.0 RPS ---
fig = newLightFig(1040, 460);
subplot(1,2,1); hold on; grid on;
b = bar(1:nM, [rip2_m, rip4_m], 'grouped');
b(1).FaceColor = cols6(1,:); b(2).FaceColor = cols6(2,:);
errorbar(b(1).XEndPoints, rip2_m, rip2_sd, 'k.', 'LineWidth', 1.3, 'CapSize', 4, 'HandleVisibility', 'off');
errorbar(b(2).XEndPoints, rip4_m, rip4_sd, 'k.', 'LineWidth', 1.3, 'CapSize', 4, 'HandleVisibility', 'off');
xticks(1:nM); xticklabels(modeShort);
xlabel('Drive Mode'); ylabel('Velocity Ripple, SD (rad/s)');
title('(a) Velocity Ripple Comparison Across 6 Modes (Valid Trials)');
ylim([0 11.5]);
legend({'2.0 RPS (12.57 rad/s)', '4.0 RPS (25.13 rad/s)'}, 'Location', 'northeast');

subplot(1,2,2); hold on; grid on;
for m = 1:nM
    [ff, PP] = calcFFT(trace2{m}, fs);
    plot(ff, PP, 'Color', cols6(m,:), 'LineWidth', 1.4, 'DisplayName', modeShort{m});
end
xlabel('Frequency (Hz)'); ylabel('Amplitude (rad/s)');
title('(b) Velocity FFT Spectrum at 2.0 RPS (12.57 rad/s)');
xlim([0 200]); legend('Location', 'northeast', 'NumColumns', 2, 'FontSize', 9.5);
saveFig(fig, fullfile(outDir, 'Fig2_3_Smoothness_Ripple_FFT.png'));

%% ========================================================================
%  PART 3: START/STOP (PULL-IN) LOSS STEP
% =========================================================================
nJ = numel(rps_jump);
ss_w_mean    = nan(nM, nJ); ss_w_sd    = nan(nM, nJ);
ss_max_rps_m = zeros(nM, 1); ss_max_rps_sd = zeros(nM, 1);
ss_max_f_m   = zeros(nM, 1); ss_n_valid    = zeros(nM, 1);

for m = 1:nM
    SPR = SPR_list(m);
    w_ok_mat  = [];
    max_ok_tr = [];
    for tr = 1:3
        [t, w, f_echo] = loadL22(sprintf('L22_StartStop_%s_T%d.mat', modeKeys{m}, tr));
        if sum(w) < 0, w = -w; end
        if max(w)/(2*pi) < 1.5
            continue;
        end
        valid = (t >= 0.1);
        w_row = nan(1, nJ);
        best_rps = 0;
        for j = 1:nJ
            f_target = rps_jump(j) * SPR;
            tol = max(5, 0.04 * f_target);
            seg = getPlateau(valid & abs(f_echo - f_target) <= tol);
            if numel(seg) >= 100
                w_val = mean(w(seg));
                w_row(j) = w_val;
                if w_val >= 0.75 * (rps_jump(j) * 2 * pi)
                    best_rps = rps_jump(j);
                end
            end
        end
        w_ok_mat(end+1, :) = w_row; %#ok<AGROW>
        max_ok_tr(end+1)   = best_rps; %#ok<AGROW>
    end
    ss_n_valid(m) = size(w_ok_mat, 1);
    if ss_n_valid(m) > 0
        ss_w_mean(m, :)  = mean(w_ok_mat, 1, 'omitnan');
        ss_w_sd(m, :)    = std(w_ok_mat, 0, 1, 'omitnan');
        ss_max_rps_m(m)  = mean(max_ok_tr);
        ss_max_rps_sd(m) = std(max_ok_tr);
        ss_max_f_m(m)    = ss_max_rps_m(m) * SPR;
    end
end

% --- รูปที่ 2.4: Start/Stop Loss Step ---
fig = newLightFig(1060, 460);
subplot(1,2,1); hold on; grid on;
plot([0 8.5], [0 8.5], 'k--', 'LineWidth', 1.4, 'DisplayName', 'Ideal 1:1 Tracking');
for m = 1:nM
    if ss_n_valid(m) > 0
        errorbar(rps_jump, ss_w_mean(m,:)/(2*pi), ss_w_sd(m,:)/(2*pi), markers6{m}, ...
            'Color', cols6(m,:), 'MarkerSize', 5.5, 'LineWidth', 1.6, 'CapSize', 4, ...
            'DisplayName', sprintf('%s (n=%d)', modeShort{m}, ss_n_valid(m)));
    end
end
xline(4.5, 'r:', 'LineWidth', 1.4, 'DisplayName', 'Loss Step Boundary (>4 RPS)');
xlabel('Step-Jump Command Speed from 0 (RPS)');
ylabel('Measured Steady-State Speed (RPS)');
title('(a) Start/Stop Speed Response & Loss Step Drop-Off');
xlim([0 8.5]); ylim([-0.3 6.2]);
legend('Location', 'northwest', 'NumColumns', 2, 'FontSize', 9);

subplot(1,2,2); hold on; grid on;
b2 = bar(1:nM, ss_max_rps_m, 0.56, 'FaceColor', 'flat');
for m = 1:nM, b2.CData(m,:) = cols6(m,:); end
errorbar(1:nM, ss_max_rps_m, ss_max_rps_sd, 'k.', 'LineWidth', 1.4, 'CapSize', 5);
for m = 1:nM
    if ss_n_valid(m) > 0
        if ss_max_f_m(m) >= 1000
            f_str = sprintf('%.1f kHz', ss_max_f_m(m)/1000);
        else
            f_str = sprintf('%d Hz', round(ss_max_f_m(m)));
        end
        text(m, ss_max_rps_m(m) + ss_max_rps_sd(m) + 0.35, ...
            sprintf('%.1f RPS\n(%s)\n[n=%d/3]', ss_max_rps_m(m), f_str, ss_n_valid(m)), ...
            'HorizontalAlignment', 'center', 'FontSize', 8.5, 'FontWeight', 'bold');
    else
        text(m, 0.35, sprintf('Stalled\n[0/3]'), ...
            'HorizontalAlignment', 'center', 'FontSize', 8.5, 'Color', [0.75 0.1 0.1], 'FontWeight', 'bold');
    end
end
xticks(1:nM); xticklabels(modeShort);
xlabel('Drive Mode'); ylabel('Max Pull-In Speed Without Loss Step (RPS)');
title('(b) Maximum Start/Stop (Pull-In) Speed (Valid Trials)');
ylim([0 5.6]);
saveFig(fig, fullfile(outDir, 'Fig2_4_StartStop_LossStep.png'));

%% ========================================================================
%  PART 4: LINEAR ACCELERATION VS LOSS STEP
% =========================================================================
nAM = numel(accelModes); nA = numel(accels_val);
acc_max_rps_m = zeros(nAM, nA); acc_max_rps_sd = zeros(nAM, nA);
acc_po_f_m    = zeros(nAM, nA); acc_po_f_sd    = zeros(nAM, nA);
acc_n_valid   = zeros(nAM, nA);

best_t = cell(nAM, nA); best_rm = cell(nAM, nA); best_rc = cell(nAM, nA); best_tr = ones(nAM, nA);

for mi = 1:nAM
    m   = accelModes(mi);
    SPR = SPR_list(m);
    for ai = 1:nA
        rps_ok = []; f_ok = [];
        peak_so_far = -1;
        for tr = 1:3
            [t, w, f_echo] = loadL22(sprintf('L22_Accel_%s_a%s_T%d.mat', modeKeys{m}, accels_str{ai}, tr));
            if sum(w) < 0, w = -w; end
            valid = (t >= 0.05);
            t = t(valid); w = w(valid); f_echo = f_echo(valid);
            
            rps_cmd  = f_echo / SPR;
            rps_meas = movmean(w, 51) / (2*pi);
            pk_rps   = max(rps_meas);
            
            if pk_rps > peak_so_far
                peak_so_far    = pk_rps;
                best_t{mi,ai}  = t;
                best_rm{mi,ai} = rps_meas;
                best_rc{mi,ai} = rps_cmd;
                best_tr(mi,ai) = tr;
            end
            
            if pk_rps >= 2.5
                rps_ok(end+1) = pk_rps; %#ok<AGROW>
                [~, idx_pk]   = max(rps_meas);
                f_ok(end+1)   = f_echo(idx_pk); %#ok<AGROW>
            end
        end
        acc_n_valid(mi, ai) = numel(rps_ok);
        if acc_n_valid(mi, ai) > 0
            acc_max_rps_m(mi, ai)  = mean(rps_ok);
            acc_max_rps_sd(mi, ai) = std(rps_ok);
            acc_po_f_m(mi, ai)     = mean(f_ok);
            acc_po_f_sd(mi, ai)    = std(f_ok);
        end
    end
end

% --- รูปที่ 2.5: Ramp Time-Series ---
fig = newLightFig(1060, 480);
cols5a = cols6(1:5, :);

subplot(1,2,1); hold on; grid on;
for ai = 1:nA
    t_s = best_t{1, ai}; r_m = best_rm{1, ai}; r_c = best_rc{1, ai};
    i0 = find(r_c > 0.1, 1, 'first'); if isempty(i0), i0 = 1; end
    t0 = t_s - t_s(i0);
    plot(t0, r_c, '--', 'Color', cols5a(ai,:)*0.6 + 0.4, 'LineWidth', 1.1, 'HandleVisibility', 'off');
    plot(t0, r_m, '-',  'Color', cols5a(ai,:), 'LineWidth', 1.7, ...
        'DisplayName', sprintf('a=%g RPS/s (T%d, Peak=%.1f RPS)', accels_val(ai), best_tr(1,ai), max(r_m)));
end
xlabel('Elapsed Ramp Time (s)'); ylabel('Angular Speed (RPS)');
title('(a) Full-Step Linear Ramp & Pull-Out (Best Valid Trials)');
xlim([0 19.5]); ylim([-0.5 20.5]);
legend('Location', 'southeast', 'FontSize', 8.8);

subplot(1,2,2); hold on; grid on;
ai_cmp = 2; % a = 3 RPS/s
t_ref = best_t{1, ai_cmp}; r_ref = best_rc{1, ai_cmp};
i0r = find(r_ref > 0.1, 1, 'first'); if isempty(i0r), i0r = 1; end
plot(t_ref - t_ref(i0r), r_ref, 'k--', 'LineWidth', 1.5, 'DisplayName', 'Command Ramp (3 RPS/s)');
for mi = 1:nAM
    t_s = best_t{mi, ai_cmp}; r_m = best_rm{mi, ai_cmp}; r_c = best_rc{mi, ai_cmp};
    i0 = find(r_c > 0.1, 1, 'first'); if isempty(i0), i0 = 1; end
    if acc_n_valid(mi, ai_cmp) > 0
        lbl = sprintf('%s (Peak=%.1f RPS, n=%d/3)', modeShort{accelModes(mi)}, acc_max_rps_m(mi,ai_cmp), acc_n_valid(mi,ai_cmp));
    else
        lbl = sprintf('%s (Startup Stall, 0/3)', modeShort{accelModes(mi)});
    end
    plot(t_s - t_s(i0), r_m, '-', 'Color', cols6(accelModes(mi),:), 'LineWidth', 1.7, 'DisplayName', lbl);
end
xlabel('Elapsed Ramp Time (s)'); ylabel('Angular Speed (RPS)');
title('(b) Mode Comparison at a = 3 RPS/s (I_{max} = 0.78 A)');
xlim([0 7.2]); ylim([-0.5 20.5]);
legend('Location', 'northwest', 'FontSize', 9);
saveFig(fig, fullfile(outDir, 'Fig2_5_Accel_Ramp_Examples.png'));

% --- รูปที่ 2.6: Pull-Out Speed & Frequency vs Linear Acceleration ---
fig = newLightFig(1060, 460);
subplot(1,2,1); hold on; grid on;
yline(4.0, 'k--', 'LineWidth', 1.3, 'DisplayName', 'Start/Stop Limit (4.0 RPS)');
for mi = 1:nAM
    m = accelModes(mi);
    if any(acc_n_valid(mi,:) > 0)
        errorbar(accels_val, acc_max_rps_m(mi,:), acc_max_rps_sd(mi,:), markers6{m}, ...
            'Color', cols6(m,:), 'MarkerFaceColor', cols6(m,:), 'MarkerSize', 6.5, ...
            'LineWidth', 1.8, 'CapSize', 5, 'DisplayName', sprintf('%s (Valid Trials)', modeLabels{m}));
        for ai = 1:nA
            text(accels_val(ai), acc_max_rps_m(mi,ai) + acc_max_rps_sd(mi,ai) + 0.85, ...
                sprintf('%.1f\n(n=%d)', acc_max_rps_m(mi,ai), acc_n_valid(mi,ai)), ...
                'HorizontalAlignment', 'center', 'FontSize', 8.5, 'Color', cols6(m,:), 'FontWeight', 'bold');
        end
    else
        plot(accels_val, zeros(1,nA), markers6{m}, 'Color', cols6(m,:), 'LineWidth', 1.3, ...
            'DisplayName', sprintf('%s (Startup Stall 0/3)', modeShort{m}));
    end
end
set(gca, 'XScale', 'log');
xticks(accels_val); xticklabels({'1', '3', '10', '25', '50'});
xlabel('Linear Acceleration, a (RPS/s) [Log Scale]');
ylabel('Max Tracked Speed Before Pull-Out (RPS)');
title('(a) Max Speed vs Acceleration (Filtered Valid Trials)');
xlim([0.7 75]); ylim([-0.8 23.0]);
legend('Location', 'southwest', 'FontSize', 8.8);

subplot(1,2,2); hold on; grid on;
yline(800, 'k--', 'LineWidth', 1.3, 'DisplayName', 'Full Start/Stop Limit (800 Hz)');
for mi = 1:nAM
    m = accelModes(mi);
    if any(acc_n_valid(mi,:) > 0)
        errorbar(accels_val, acc_po_f_m(mi,:), acc_po_f_sd(mi,:), markers6{m}, ...
            'Color', cols6(m,:), 'MarkerFaceColor', cols6(m,:), 'MarkerSize', 6.5, ...
            'LineWidth', 1.8, 'CapSize', 5, 'DisplayName', sprintf('%s (Valid Trials)', modeShort{m}));
        for ai = 1:nA
            text(accels_val(ai), acc_po_f_m(mi,ai) + acc_po_f_sd(mi,ai) + 170, ...
                sprintf('%.0f Hz', acc_po_f_m(mi,ai)), ...
                'HorizontalAlignment', 'center', 'FontSize', 8.5, 'Color', cols6(m,:), 'FontWeight', 'bold');
        end
    else
        plot(accels_val, zeros(1,nA), markers6{m}, 'Color', cols6(m,:), 'LineWidth', 1.3, ...
            'DisplayName', sprintf('%s (Stall 0/3)', modeShort{m}));
    end
end
set(gca, 'XScale', 'log');
xticks(accels_val); xticklabels({'1', '3', '10', '25', '50'});
xlabel('Linear Acceleration, a (RPS/s) [Log Scale]');
ylabel('Pull-Out Pulse Frequency (Hz)');
title('(b) Pull-Out Pulse Frequency vs Acceleration');
xlim([0.7 75]); ylim([-150 4500]);
legend('Location', 'southwest', 'FontSize', 8.8);
saveFig(fig, fullfile(outDir, 'Fig2_6_Accel_PullOut_Summary.png'));

fprintf('\n==================================================================\n');
fprintf('  เสร็จสิ้น! อัปเดตกราฟพื้นขาว Lab 2.2 ครบ 6 รูปที่: %s\n', fullfile(pwd, outDir));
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

function seg = getPlateau(mask)
    idx = find(mask);
    if numel(idx) < 150, seg = []; return; end
    splits = [0; find(diff(idx) > 20); numel(idx)];
    [~, bi] = max(diff(splits));
    block = idx(splits(bi)+1 : splits(bi+1));
    n = numel(block);
    seg = block(round(0.30*n)+1 : round(0.85*n));
end

function [t, w, f_echo] = loadL22(filename)
    S = load(filename, 'out');
    ds = S.out.logsout;
    t = []; w = []; f_echo = [];
    for i = 1:ds.numElements
        el = ds.getElement(i); nm = lower(el.Name); v = el.Values;
        if isempty(t), t = double(v.Time(:)); end
        d = double(v.Data(:));
        if contains(nm, 'vel') || contains(nm, 'speed'), w = d;
        elseif contains(nm, 'stepper') || contains(nm, 'freq'), f_echo = d;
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
