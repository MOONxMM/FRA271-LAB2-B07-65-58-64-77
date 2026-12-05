%% =========================================================================
%  FRA271 / RMX - Lab 2.2 Stepper Motor Full Automated Acquisition (v3)
%  Vref = 0.39 V (Imax = 0.78 A) | Safe Cooldown | Auto-Log Signals
%  Automation script for Simulink model: MotorXploer.slx
% ==========================================================================
clear; clc;

origModel    = 'MotorXploer';
autoModel    = 'MotorXploer_AutoL22';
nTrials      = 3;
trialPause   = 1.5;   % พักระหว่างรอบ (วินาที, EN = 1)
modeCooldown = 3.0;   % พักตอนเปลี่ยนโหมด (วินาที, EN = 1)
Vref_V       = 0.39;  % ค่าที่ปรับวัดจริงบน DRV8825 (0.39 V)
Imax_A       = 2 * Vref_V; % 0.78 A/phase

%% 1. เตรียมสำเนาโมเดล Simulink (ไม่แตะไฟล์ MotorXploer.slx ต้นฉบับ)
fprintf('=== [1/3] กำลังเตรียมโมเดลออโต้ %s (Vref=%.2fV, Imax=%.2fA) ===\n', ...
    autoModel, Vref_V, Imax_A);
if ~bdIsLoaded(origModel)
    load_system(origModel);
end

repBlks = find_system(origModel, 'MaskType', 'Repeating Sequence Stair');
if ~isempty(repBlks)
    error(['พบกล่อง Repeating Sequence Stair ค้างอยู่ใน MotorXploer.slx!\n' ...
           'กรุณาลบออก ต่อสายกล่อง PWM Range กลับเข้าที่เดิม กด Ctrl+S แล้วรันใหม่']);
end

if bdIsLoaded(autoModel)
    close_system(autoModel, 0);
end
if isfile([autoModel '.slx'])
    delete([autoModel '.slx']);
end

save_system(origModel, autoModel);
load_system(autoModel);

fsStr = get_param(autoModel, 'FixedStep');
Ts = str2double(fsStr);
if isnan(Ts) || Ts <= 0
    Ts = 0.001;
    fwSampleTime = '-1';
else
    fwSampleTime = fsStr;
end
fprintf('  -> FixedStep = %s (ใช้ Ts สร้างเวกเตอร์ = %.4f s)\n', fsStr, Ts);

sats = find_system(autoModel, 'BlockType', 'Saturate');
for i = 1:numel(sats)
    fprintf('  -> Saturation [%s]: [%s, %s]\n', ...
        sats{i}, get_param(sats{i}, 'LowerLimit'), get_param(sats{i}, 'UpperLimit'));
end

enableLoggingByName(autoModel, {'Motor Angular Velocity', 'Stepper Frequency (echo)', 'Current (PA1)'});

set_param([autoModel '/PWM Range'],       'Value', '0');
set_param([autoModel '/Motor Frequency'], 'Value', '10000');
set_param([autoModel '/DIR'],             'Value', '0');

replaceWithFromWorkspace(autoModel, 'Stepper Frequency', 'StepFreq_FW', 'step_freq_ts', 'on',  'Setting to zero',     fwSampleTime);
replaceWithFromWorkspace(autoModel, 'EN',                'EN_FW',       'en_ts',        'off', 'Holding final value', fwSampleTime);
save_system(autoModel);

cleanupObj = onCleanup(@() safeDisableStepper(autoModel, Ts));

%% 2. Self-Test 4 วินาที
fprintf('\n=== [2/3] Self-Test: Full Step 200 Hz (คาดหวัง ~6.28 rad/s) ===\n');
setModePins(autoModel, 0, 0, 0);
T_test = 4.0;
t_vec  = (0:Ts:T_test)';
f_vec  = zeros(size(t_vec));
en_vec = zeros(size(t_vec));
f_vec(t_vec >= 0.5 & t_vec < 3.0) = 200;
en_vec(t_vec >= T_test - 0.5)     = 1;

outTest = runSingleSim(autoModel, t_vec, f_vec, en_vec, T_test);
wTest   = outTest.logsout.getElement('Motor Angular Velocity').Values;
wMean   = mean(abs(wTest.Data(wTest.Time >= 1.2 & wTest.Time <= 2.8)));
fprintf('  -> วัดความเร็วได้: %.2f rad/s (ทฤษฎี = 6.28 rad/s)\n', wMean);

try
    fEcho = outTest.logsout.getElement('Stepper Frequency (echo)').Values;
    fEchoMean = mean(fEcho.Data(fEcho.Time >= 1.2 & fEcho.Time <= 2.8));
    fprintf('  -> Stepper Frequency (echo): %.1f Hz (บันทึกครบแล้ว)\n', fEchoMean);
catch
    warning('ไม่พบสัญญาณ Stepper Frequency (echo) ใน logsout (แต่ยังวิเคราะห์จากความถี่คำสั่งได้)');
end

if wMean < 2.5
    error(['[FAIL] Self-Test ไม่ผ่าน! ความเร็วต่ำเกินไป (%.2f rad/s)\n' ...
           'เช็ก 1) เปิด Cut off switch หรือยัง 2) จัมเปอร์ DRV8825 6 เส้น 3) สายเฟส Stepper'], wMean);
end
fprintf('  -> [PASS] Self-Test ผ่าน! เริ่มเก็บข้อมูลอัตโนมัติ (~25-28 นาที)\n\n');
pause(2);

%% พารามิเตอร์การทดลอง
modes = { ...
    'Full', 0, 0, 0, 200; ...
    'Half', 1, 0, 0, 400; ...
    '1_4',  0, 1, 0, 800; ...
    '1_8',  1, 1, 0, 1600; ...
    '1_16', 0, 0, 1, 3200; ...
    '1_32', 1, 0, 1, 6400 };

rps_sweep  = [0.25 0.5 1.0 1.5 2.0 3.0 4.0 5.0];
rps_jump   = [0.5 1.0 1.5 2.0 3.0 4.0 5.0 6.0 8.0];
accels_rps = [1.0 3.0 10.0 25.0 50.0];
max_rps_p4 = 18.0;
accelModes = 1:4;

totalRuns = (size(modes,1)*3) + (size(modes,1)*3) + (size(modes,1)*3) + (length(accelModes)*length(accels_rps)*3);
runIdx = 0;
tStartAll = tic;

%% PART 1: Speed vs Frequency Sweep (6 โหมด x 3 รอบ = 18 ไฟล์)
fprintf('=== PART 1/4: Speed vs Frequency (6 โหมด x 3 รอบ) ===\n');
stepDur = 2.5;
T_p1    = 0.5 + length(rps_sweep)*stepDur + 0.5;
t_p1    = (0:Ts:T_p1)';

for m = 1:size(modes,1)
    mName = modes{m,1}; spr = modes{m,5};
    setModePins(autoModel, modes{m,2}, modes{m,3}, modes{m,4});

    f_p1  = zeros(size(t_p1));
    en_p1 = zeros(size(t_p1));
    for k = 1:length(rps_sweep)
        t1 = 0.5 + (k-1)*stepDur;
        f_p1(t_p1 >= t1 & t_p1 < t1 + stepDur) = rps_sweep(k) * spr;
    end
    en_p1(t_p1 >= T_p1 - 0.5) = 1;

    ranAny = false;
    for tr = 1:nTrials
        runIdx = runIdx + 1;
        fname = sprintf('L22_Sweep_%s_T%d.mat', mName, tr);
        if isfile(fname)
            fprintf('  [%3d/%3d] Skip (มีแล้ว): %s\n', runIdx, totalRuns, fname);
            continue;
        end
        ranAny = true;
        fprintf('  [%3d/%3d | %.1f นาที] รัน %s ... ', runIdx, totalRuns, toc(tStartAll)/60, fname);
        out = runSingleSim(autoModel, t_p1, f_p1, en_p1, T_p1);
        save(fname, 'out');
        clearSDI();
        fprintf('OK\n');
        pause(trialPause);
    end
    if ranAny, pause(modeCooldown); end
end

%% PART 2: Smoothness & Stepping Motion (0.2 & 1.0 RPS | 6 โหมด x 3 รอบ = 18 ไฟล์)
fprintf('\n=== PART 2/4: Smoothness & Motion Quality (0.2 & 1.0 RPS | 6 โหมด x 3 รอบ) ===\n');
T_p2 = 12.0;
t_p2 = (0:Ts:T_p2)';

for m = 1:size(modes,1)
    mName = modes{m,1}; spr = modes{m,5};
    setModePins(autoModel, modes{m,2}, modes{m,3}, modes{m,4});

    f_p2  = zeros(size(t_p2));
    en_p2 = zeros(size(t_p2));
    f_p2(t_p2 >= 0.5 & t_p2 < 5.5)  = 0.2 * spr;
    f_p2(t_p2 >= 6.5 & t_p2 < 11.5) = 1.0 * spr;
    en_p2(t_p2 >= T_p2 - 0.5)       = 1;

    ranAny = false;
    for tr = 1:nTrials
        runIdx = runIdx + 1;
        fname = sprintf('L22_Smooth_%s_T%d.mat', mName, tr);
        if isfile(fname)
            fprintf('  [%3d/%3d] Skip (มีแล้ว): %s\n', runIdx, totalRuns, fname);
            continue;
        end
        ranAny = true;
        fprintf('  [%3d/%3d | %.1f นาที] รัน %s ... ', runIdx, totalRuns, toc(tStartAll)/60, fname);
        out = runSingleSim(autoModel, t_p2, f_p2, en_p2, T_p2);
        save(fname, 'out');
        clearSDI();
        fprintf('OK\n');
        pause(trialPause);
    end
    if ranAny, pause(modeCooldown); end
end

%% PART 3: Start/Stop Frequency (6 โหมด x 3 รอบ = 18 ไฟล์)
fprintf('\n=== PART 3/4: Start/Stop Frequency / Abrupt Loss Step (6 โหมด x 3 รอบ) ===\n');
onDur  = 1.2;
offDur = 0.8;
cycDur = onDur + offDur;
T_p3   = 0.5 + length(rps_jump)*cycDur + 0.5;
t_p3   = (0:Ts:T_p3)';

for m = 1:size(modes,1)
    mName = modes{m,1}; spr = modes{m,5};
    setModePins(autoModel, modes{m,2}, modes{m,3}, modes{m,4});

    f_p3  = zeros(size(t_p3));
    en_p3 = zeros(size(t_p3));
    for k = 1:length(rps_jump)
        t1 = 0.5 + (k-1)*cycDur;
        f_p3(t_p3 >= t1 & t_p3 < t1 + onDur) = rps_jump(k) * spr;
    end
    en_p3(t_p3 >= T_p3 - 0.5) = 1;

    ranAny = false;
    for tr = 1:nTrials
        runIdx = runIdx + 1;
        fname = sprintf('L22_StartStop_%s_T%d.mat', mName, tr);
        if isfile(fname)
            fprintf('  [%3d/%3d] Skip (มีแล้ว): %s\n', runIdx, totalRuns, fname);
            continue;
        end
        ranAny = true;
        fprintf('  [%3d/%3d | %.1f นาที] รัน %s ... ', runIdx, totalRuns, toc(tStartAll)/60, fname);
        out = runSingleSim(autoModel, t_p3, f_p3, en_p3, T_p3);
        save(fname, 'out');
        clearSDI();
        fprintf('OK\n');
        pause(trialPause);
    end
    if ranAny, pause(modeCooldown); end
end

%% PART 4: Linear Acceleration vs Loss Step (4 โหมด x 5 ความเร่ง x 3 รอบ = 60 ไฟล์)
fprintf('\n=== PART 4/4: Linear Acceleration vs Loss Step (4 โหมด x 5 ความเร่ง x 3 รอบ) ===\n');

for m = accelModes
    mName = modes{m,1}; spr = modes{m,5};
    setModePins(autoModel, modes{m,2}, modes{m,3}, modes{m,4});

    ranAnyMode = false;
    for a = accels_rps
        t_ramp = max_rps_p4 / a;
        T_p4   = 0.5 + t_ramp + 1.0 + 0.5;
        t_p4   = (0:Ts:T_p4)';
        f_p4   = zeros(size(t_p4));
        en_p4  = zeros(size(t_p4));

        m_ramp = (t_p4 >= 0.5) & (t_p4 < 0.5 + t_ramp);
        m_hold = (t_p4 >= 0.5 + t_ramp) & (t_p4 < 0.5 + t_ramp + 1.0);
        f_p4(m_ramp) = a * (t_p4(m_ramp) - 0.5) * spr;
        f_p4(m_hold) = max_rps_p4 * spr;
        en_p4(t_p4 >= T_p4 - 0.5) = 1;

        aTag = strrep(sprintf('%.1f', a), '.', 'p');
        for tr = 1:nTrials
            runIdx = runIdx + 1;
            fname = sprintf('L22_Accel_%s_a%s_T%d.mat', mName, aTag, tr);
            if isfile(fname)
                fprintf('  [%3d/%3d] Skip (มีแล้ว): %s\n', runIdx, totalRuns, fname);
                continue;
            end
            ranAnyMode = true;
            fprintf('  [%3d/%3d | %.1f นาที] รัน %s (%.1fs) ... ', ...
                runIdx, totalRuns, toc(tStartAll)/60, fname, T_p4);
            out = runSingleSim(autoModel, t_p4, f_p4, en_p4, T_p4);
            save(fname, 'out');
            clearSDI();
            fprintf('OK\n');
            pause(trialPause);
        end
    end
    if ranAnyMode, pause(modeCooldown); end
end

save('L22_MetaConfig.mat', 'modes', 'rps_sweep', 'rps_jump', 'accels_rps', ...
    'max_rps_p4', 'accelModes', 'Ts', 'onDur', 'offDur', 'Vref_V', 'Imax_A');

fprintf('\n====================================================================\n');
fprintf('  เสร็จสิ้นครบทั้งหมด! ใช้เวลารวม %.1f นาที (ปิดไฟ Stepper EN=1 แล้ว)\n', toc(tStartAll)/60);
fprintf('====================================================================\n');

%% Local Helper Functions
function enableLoggingByName(mdl, targetNames)
    lines = find_system(mdl, 'FindAll', 'on', 'Type', 'line');
    for i = 1:numel(lines)
        try
            srcPh = get_param(lines(i), 'SrcPortHandle');
            if srcPh == -1, continue; end
            nm1 = get_param(lines(i), 'Name');
            nm2 = get_param(srcPh, 'Name');
            if any(strcmp(nm1, targetNames)) || any(strcmp(nm2, targetNames))
                set_param(srcPh, 'DataLogging', 'on');
            end
        catch
        end
    end
end

function replaceWithFromWorkspace(mdl, blkName, fwName, varName, interpMode, afterFinal, sampleTimeStr)
    blkPath = [mdl '/' blkName];
    ph = get_param(blkPath, 'PortHandles');
    lh = get_param(ph.Outport(1), 'Line');
    if lh == -1
        error('ไม่พบเส้นสัญญาณออกจากบล็อก %s กรุณาเช็กใน MotorXploer.slx', blkPath);
    end
    dstPorts = get_param(lh, 'DstPortHandle');
    pos = get_param(blkPath, 'Position');
    delete_line(lh);
    delete_block(blkPath);

    fwPath = [mdl '/' fwName];
    add_block('simulink/Sources/From Workspace', fwPath, ...
        'Position', pos, ...
        'VariableName', varName, ...
        'SampleTime', sampleTimeStr, ...
        'Interpolate', interpMode, ...
        'ZeroCross', 'off', ...
        'OutputAfterFinalValue', afterFinal);
    fwPh = get_param(fwPath, 'PortHandles');
    for k = 1:numel(dstPorts)
        add_line(mdl, fwPh.Outport(1), dstPorts(k), 'autorouting', 'on');
    end
end

function setModePins(mdl, m0, m1, m2)
    set_param([mdl '/M0'], 'Value', num2str(m0));
    set_param([mdl '/M1'], 'Value', num2str(m1));
    set_param([mdl '/M2'], 'Value', num2str(m2));
end

function out = runSingleSim(mdl, t_vec, f_vec, en_vec, T_stop)
    assignin('base', 'step_freq_ts', timeseries(f_vec(:), t_vec(:)));
    assignin('base', 'en_ts',        timeseries(en_vec(:), t_vec(:)));
    out = sim(mdl, 'StopTime', sprintf('%.3f', T_stop));
end

function clearSDI()
    try
        Simulink.sdi.clear;
    catch
    end
end

function safeDisableStepper(mdl, Ts)
    try
        if bdIsLoaded(mdl)
            t_off = (0:Ts:0.5)';
            assignin('base', 'step_freq_ts', timeseries(zeros(size(t_off)), t_off));
            assignin('base', 'en_ts',        timeseries(ones(size(t_off)),  t_off));
            sim(mdl, 'StopTime', '0.5');
            fprintf('\n[Safety] ส่งคำสั่ง EN = 1 ปิดไฟเลี้ยง Stepper เรียบร้อยแล้ว\n');
        end
    catch
    end
end
