%% inspect_Lab22.m — สแกนโครงสร้างและตัวแปรในไฟล์ Lab 2.2
clc;
fprintf('=== จำนวนไฟล์ L22_*.mat ในโฟลเดอร์ปัจจุบัน: %d ไฟล์ ===\n\n', numel(dir('L22_*.mat')));

if isfile('L22_MetaConfig.mat')
    fprintf('--- L22_MetaConfig.mat ---\n');
    M = load('L22_MetaConfig.mat');
    disp(M);
end

sampleFiles = { ...
    'L22_Sweep_Full_T1.mat', ...
    'L22_Sweep_1_32_T1.mat', ...
    'L22_Smooth_Full_T1.mat', ...
    'L22_StartStop_Full_T1.mat', ...
    'L22_Accel_Full_a10p0_T1.mat' ...
};

for k = 1:numel(sampleFiles)
    fn = sampleFiles{k};
    fprintf('--------------------------------------------------\n');
    fprintf('FILE: %s\n', fn);
    if ~isfile(fn)
        fprintf('  [ไม่พบไฟล์นี้]\n');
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
            t = double(v.Time(:)); d = double(v.Data(:));
            dt = median(diff(t));
            fprintf('       [%d] %-28s | N=%d, T=%.2fs, dt=%.4fs | min=%.2f, mean=%.2f, max=%.2f\n', ...
                i, nm, numel(d), t(end)-t(1), dt, min(d), mean(d), max(d));
        end
    end
end
