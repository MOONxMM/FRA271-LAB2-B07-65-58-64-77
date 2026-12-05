%% inspect_Lab21.m — สแกนโครงสร้างและค่าตัวแทนในไฟล์ Lab 2.1
clc;
fprintf('=== จำนวนไฟล์ L21_*.mat ในโฟลเดอร์ปัจจุบัน: %d ไฟล์ ===\n\n', numel(dir('L21_*.mat')));

sampleFiles = { ...
    'L21_LC_0g_T1.mat', ...
    'L21_LC_9878g_T1.mat', ...
    'L21_Stall_10_T1.mat', ...
    'L21_Stall_100_T1.mat', ...
    'L21_NoLoad_T1.mat', ...
    'L21_PWM_1000Hz_T1.mat', ...
    'L21_FFT_50_T1.mat', ...
    'L21_LAP_10000Hz_T1.mat' ...
};

for k = 1:numel(sampleFiles)
    fn = sampleFiles{k};
    fprintf('--------------------------------------------------\n');
    fprintf('FILE: %s\n', fn);
    if ~isfile(fn)
        fprintf('  [ไม่พบไฟล์นี้ในโฟลเดอร์ปัจจุบัน]\n');
        continue;
    end
    S = load(fn);
    vars = fieldnames(S);
    fprintf('  Top-level vars: %s\n', strjoin(vars', ', '));
    for v = 1:numel(vars)
        val = S.(vars{v});
        if isa(val, 'Simulink.SimulationOutput')
            w = val.who;
            fprintf('    -> %s (SimulationOutput): %s\n', vars{v}, strjoin(w', ', '));
            if any(strcmp(w, 'logsout'))
                printDataset(val.logsout);
            end
        elseif isa(val, 'Simulink.SimulationData.Dataset')
            fprintf('    -> %s (Dataset)\n', vars{v});
            printDataset(val);
        elseif isa(val, 'timeseries')
            t = val.Time; d = double(val.Data(:));
            dt = median(diff(t));
            fprintf('    -> %s (timeseries) N=%d, T=%.2fs, dt=%.4fs | min=%.2f, mean=%.2f, max=%.2f\n', ...
                vars{v}, numel(d), t(end)-t(1), dt, min(d), mean(d), max(d));
        end
    end
end

function printDataset(ds)
    for i = 1:ds.numElements
        el = ds.getElement(i);
        nm = el.Name;
        if isempty(nm), nm = sprintf('Element_%d', i); end
        v = el.Values;
        if isa(v, 'timeseries')
            t = v.Time; d = double(v.Data(:));
            dt = median(diff(t));
            fprintf('       [%d] %-28s | N=%d, T=%.2fs, dt=%.4fs | min=%.2f, mean=%.2f, max=%.2f\n', ...
                i, nm, numel(d), t(end)-t(1), dt, min(d), mean(d), max(d));
        end
    end
end
