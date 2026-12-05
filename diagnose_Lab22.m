%% diagnose_Lab22.m — สแกนความเร็วสูงสุดจริงรายไฟล์ (T1 / T2 / T3) ครบทั้ง 114 ไฟล์
clc;
modeKeys  = {'Full', 'Half', '1_4', '1_8', '1_16', '1_32'};
modeShort = {'Full', 'Half', '1/4', '1/8', '1/16', '1/32'};
accStr    = {'1p0', '3p0', '10p0', '25p0', '50p0'};
accVal    = [1, 3, 10, 25, 50];

fprintf('=== PART 1: SWEEP [max|w| rad/s] (Expected ~31.4 rad/s) ===\n');
fprintf('  Mode |    T1    |    T2    |    T3    | max_f_echo\n');
for m = 1:6
    v = zeros(1,3); mf = 0;
    for tr = 1:3
        [~, w, fe] = readL22(sprintf('L22_Sweep_%s_T%d.mat', modeKeys{m}, tr));
        v(tr) = max(abs(w)); mf = max(mf, max(fe));
    end
    fprintf('  %-4s | %8.2f | %8.2f | %8.2f | %8.0f Hz\n', modeShort{m}, v(1), v(2), v(3), mf);
end

fprintf('\n=== PART 2: SMOOTHNESS [max|w| rad/s] (Expected ~6.3 rad/s) ===\n');
fprintf('  Mode |    T1    |    T2    |    T3    | mean|w| (T1, T2, T3)\n');
for m = 1:6
    v = zeros(1,3); mv = zeros(1,3);
    for tr = 1:3
        [~, w, ~] = readL22(sprintf('L22_Smooth_%s_T%d.mat', modeKeys{m}, tr));
        v(tr) = max(abs(w)); mv(tr) = mean(abs(w));
    end
    fprintf('  %-4s | %8.2f | %8.2f | %8.2f | (%.2f, %.2f, %.2f)\n', modeShort{m}, v(1), v(2), v(3), mv(1), mv(2), mv(3));
end

fprintf('\n=== PART 3: START/STOP [max|w| in RPS] ===\n');
fprintf('  Mode |   T1 RPS |   T2 RPS |   T3 RPS | max_f_echo\n');
for m = 1:6
    v = zeros(1,3); mf = 0;
    for tr = 1:3
        [~, w, fe] = readL22(sprintf('L22_StartStop_%s_T%d.mat', modeKeys{m}, tr));
        v(tr) = max(abs(w))/(2*pi); mf = max(mf, max(fe));
    end
    fprintf('  %-4s | %8.2f | %8.2f | %8.2f | %8.0f Hz\n', modeShort{m}, v(1), v(2), v(3), mf);
end

fprintf('\n=== PART 4: ACCEL [max|w| in RPS for T1, T2, T3] (Command ramps to 18 RPS) ===\n');
for m = 1:4
    fprintf('  Mode %-4s:\n', modeShort{m});
    for a = 1:5
        v = zeros(1,3); mf = 0;
        for tr = 1:3
            [~, w, fe] = readL22(sprintf('L22_Accel_%s_a%s_T%d.mat', modeKeys{m}, accStr{a}, tr));
            v(tr) = max(abs(w))/(2*pi); mf = max(mf, max(fe));
        end
        fprintf('    a=%2g RPS/s -> T1=%6.2f | T2=%6.2f | T3=%6.2f  (max_f=%.0f Hz)\n', ...
            accVal(a), v(1), v(2), v(3), mf);
    end
end

function [t, w, fe] = readL22(fn)
    S = load(fn, 'out'); ds = S.out.logsout;
    t = []; w = []; fe = [];
    for i = 1:ds.numElements
        el = ds.getElement(i); nm = lower(el.Name); v = el.Values;
        if isempty(t), t = double(v.Time(:)); end
        d = double(v.Data(:));
        if contains(nm, 'vel') || contains(nm, 'speed'), w = d;
        elseif contains(nm, 'stepper') || contains(nm, 'freq'), fe = d;
        end
    end
end
