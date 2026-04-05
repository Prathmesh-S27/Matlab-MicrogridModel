%% CREATE_GRID_INVERTER_MODEL
%  =========================================================================
%  Grid-Connected Three-Phase Inverter with Fault Detection
%  Builds: models/GridInverterModel.slx
%
%  Requires: Simscape Electrical / Specialized Power Systems (R2022b)
%  Library:  powerlib
%
%  All local functions (safeSet, dumpMask) are at the END of this file.
%  =========================================================================

%% ========================================================================
%  0.  PARAMETERS
%  ========================================================================
Vdc      = 800;          Cdc      = 2200e-6;
Lf       = 2e-3;         Rf       = 0.1;
Vgrid    = 480;          Fgrid    = 60;
Pload    = 10e3;         Qload    = 100;
Fsw      = 10e3;         ma       = 0.85;
Ts_sim   = 5e-6;         Tfinal   = 0.2;
fault_on = 0.1;          fault_off= 0.15;
V_thresh = 200;          I_thresh = 1000;  % normal ~570A; fault >3000A

failedConn = {};

%% ========================================================================
%  1.  CREATE MODEL
%  ========================================================================
mdl = 'GridInverterModel';
if bdIsLoaded(mdl), close_system(mdl, 0); end
new_system(mdl);
open_system(mdl);
set_param(mdl, 'Solver','ode23tb', 'StopTime',num2str(Tfinal), ...
    'MaxStep',num2str(Ts_sim));

%% ========================================================================
%  2.  POWERGUI
%  ========================================================================
add_block('powerlib/powergui', [mdl '/powergui'], ...
    'Position', [30 15 130 65]);
dumpMask([mdl '/powergui']);
safeSet([mdl '/powergui'], ...
    {'SimulationMode','SimulationType','Simulation_type','SimType','SolverType'}, 'Discrete');
safeSet([mdl '/powergui'], ...
    {'SampleTime','Ts','Sample_time','SamplingTime','Ts_discrete'}, num2str(Ts_sim));
fprintf('  powergui added.\n');

%% ========================================================================
%  3.  DC SOURCE + CAPACITOR + GROUND
%  ========================================================================
add_block('powerlib/Electrical Sources/DC Voltage Source', ...
    [mdl '/DC_Source'], 'Position', [50 110 100 190]);
dumpMask([mdl '/DC_Source']);
safeSet([mdl '/DC_Source'], {'Amplitude','Vdc','DC','V0','e0','Voltage'}, num2str(Vdc));

add_block('powerlib/Elements/Ground', [mdl '/Gnd'], 'Position', [65 220 85 250]);

add_block('powerlib/Elements/Series RLC Branch', [mdl '/DC_Cap'], ...
    'Position', [170 110 210 190]);
dumpMask([mdl '/DC_Cap']);
safeSet([mdl '/DC_Cap'], {'BranchType','Type'}, 'RC');
safeSet([mdl '/DC_Cap'], {'Resistance','R'}, '0.01');   % small R breaks V-src // C constraint
safeSet([mdl '/DC_Cap'], {'Capacitance','C'}, num2str(Cdc));
fprintf('  DC side added.\n');

%% ========================================================================
%  4.  UNIVERSAL BRIDGE (3-arm IGBT/Diodes)
%  ========================================================================
add_block('powerlib/Power Electronics/Universal Bridge', ...
    [mdl '/Inverter'], 'Position', [280 100 380 200]);
dumpMask([mdl '/Inverter']);

%  Set each parameter trying multiple candidate names
safeSet([mdl '/Inverter'], ...
    {'Arms','NumberOfBridgeArms','NumberArms','arms'}, '3');
safeSet([mdl '/Inverter'], ...
    {'Device','PowerElectronicDevice','SwitchType', ...
     'Power_Electronic_device','Power_electronic_device'}, 'IGBT / Diodes');
safeSet([mdl '/Inverter'], {'Ron','RonDevices','Ron_device'}, '1e-3');
safeSet([mdl '/Inverter'], ...
    {'ForwardVoltage','ForwardVoltageDevices','Vf','VfDevices'}, '0');
% Note: Ron/ForwardVoltage in this mask apply to the main device.
% Diode Ron is fixed at the mask level for IGBT/Diodes device type.
safeSet([mdl '/Inverter'], ...
    {'SnubberResistance','Rs','Snubber_Resistance','Rs_snubber'}, '1e5');
safeSet([mdl '/Inverter'], ...
    {'SnubberCapacitance','Cs','Snubber_Capacitance','Cs_snubber'}, 'inf');
fprintf('  Inverter added.\n');

%% ========================================================================
%  5.  LC FILTER (3 x RL branch)
%  ========================================================================
yPos = [85 155 225];
filterNames = {'L_A','L_B','L_C'};
for k = 1:3
    blk = [mdl '/' filterNames{k}];
    add_block('powerlib/Elements/Series RLC Branch', blk, ...
        'Position', [450 yPos(k)-15 540 yPos(k)+15]);
    safeSet(blk, {'BranchType','Type'}, 'RL');
    safeSet(blk, {'Resistance','R'}, num2str(Rf));
    safeSet(blk, {'Inductance','L'}, num2str(Lf));
end
dumpMask([mdl '/L_A']);
fprintf('  LC filters added.\n');

%% ========================================================================
%  6.  BREAKERS (3 x initially closed)
%  ========================================================================
brkNames = {'BRK_A','BRK_B','BRK_C'};
for k = 1:3
    blk = [mdl '/' brkNames{k}];
    add_block('powerlib/Elements/Breaker', blk, ...
        'Position', [600 yPos(k)-20 670 yPos(k)+20]);
    safeSet(blk, {'BreakerResistance','Ron','Resistance','Breaker_resistance'}, '0.01');
    safeSet(blk, {'InitialState','Initial_state','InitState','Initial_State'}, '1');
    % Use INTERNAL switching (External=off) so the breaker stays closed
    % per InitialState=1.  SwitchingTimes=[100] is well past Tfinal.
    safeSet(blk, {'External','ExternalControl','external'}, 'off');
    % High-value resistive snubber (Cs=inf → short-circuits C, leaving
    % only Rs=1 MΩ in parallel with the switch).  This provides the
    % parallel current path required when the breaker (current source)
    % is in series with the inductive RL filter branches.
    safeSet(blk, {'SnubberResistance','Rs','Snubber_resistance'}, '1e6');
    safeSet(blk, {'SnubberCapacitance','Cs','Snubber_capacitance'}, 'inf');
    safeSet(blk, {'SwitchingTimes','Transition_times','switching_times','Switching_times'}, '[100]');
end
dumpMask([mdl '/BRK_A']);
fprintf('  Breakers added.\n');

%% ========================================================================
%  7.  THREE-PHASE V-I MEASUREMENT
%  ========================================================================
add_block('powerlib/Measurements/Three-Phase V-I Measurement', ...
    [mdl '/VI_PCC'], 'Position', [740 300 850 390]);
dumpMask([mdl '/VI_PCC']);
safeSet([mdl '/VI_PCC'], ...
    {'VoltageMeasurement','Vmeasurement','Voltage_Measurement','SetVoltage'}, ...
    'phase-to-ground');
safeSet([mdl '/VI_PCC'], ...
    {'CurrentMeasurement','Imeasurement','Current_Measurement','SetCurrent','MeasureCurrent'}, ...
    'yes');
fprintf('  VI measurement added.\n');

%% ========================================================================
%  8.  THREE-PHASE FAULT
%  ========================================================================
faultLibPaths = {
    'powerlib/Elements/Three-Phase Fault'
    'powerlib/Three-Phase/Three-Phase Fault'
    'ee_lib/Sources/Faults/Three-Phase Fault'
};
faultAdded = false;
for fp = faultLibPaths'
    try
        add_block(fp{1}, [mdl '/Fault'], 'Position', [880 30 960 90]);
        faultAdded = true;
        fprintf('  Fault block from: %s\n', fp{1});
        break;
    catch
    end
end
if ~faultAdded
    add_block('simulink/Ports & Subsystems/Subsystem', [mdl '/Fault'], ...
        'Position', [880 30 960 90]);
    fprintf('  WARNING: Three-Phase Fault not found. Placeholder added.\n');
end
dumpMask([mdl '/Fault']);
safeSet([mdl '/Fault'], {'FaultA','Fault_A','PhaseA'}, 'on');
safeSet([mdl '/Fault'], {'FaultB','Fault_B','PhaseB'}, 'on');
safeSet([mdl '/Fault'], {'FaultC','Fault_C','PhaseC'}, 'on');
safeSet([mdl '/Fault'], {'GroundFault','Ground_Fault','Gnd'}, 'on');
safeSet([mdl '/Fault'], {'FaultResistance','Rf','Ron','Fault_resistance'}, '0.001');
safeSet([mdl '/Fault'], {'GroundResistance','Rg','Ground_resistance'}, '0.001');
safeSet([mdl '/Fault'], ...
    {'SwitchTimes','SwitchingTimes','Transition_times','switching_times','Switching_times'}, ...
    sprintf('[%g %g]', fault_on, fault_off));
fprintf('  Fault configured.\n');

%% ========================================================================
%  9.  THREE-PHASE LOAD
%  ========================================================================
loadPaths = {
    'powerlib/Elements/Three-Phase Series RLC Load'
    'powerlib/Three-Phase/Three-Phase Series RLC Load'
};
loadAdded = false;
for lp = loadPaths'
    try
        add_block(lp{1}, [mdl '/Load'], 'Position', [880 120 960 190]);
        loadAdded = true;
        fprintf('  Load from: %s\n', lp{1});
        break;
    catch
    end
end
if ~loadAdded
    fprintf('  WARNING: Load block not found.\n');
end
dumpMask([mdl '/Load']);
safeSet([mdl '/Load'], {'NominalVoltage','Vn','V_rated','Nominal_Voltage'}, num2str(Vgrid));
safeSet([mdl '/Load'], {'NominalFrequency','fn','F_rated','Freq','Nominal_Frequency'}, num2str(Fgrid));
safeSet([mdl '/Load'], {'ActivePower','P','Pactive','Active_Power'}, num2str(Pload));
safeSet([mdl '/Load'], {'InductivePower','QL','Qinductive','Inductive_Power'}, num2str(Qload));
safeSet([mdl '/Load'], {'CapacitivePower','QC','Qcapacitive','Capacitive_Power'}, '0');
fprintf('  Load added.\n');

%% ========================================================================
%  10.  GRID (Three-Phase Source)
%  ========================================================================
add_block('powerlib/Electrical Sources/Three-Phase Source', [mdl '/Grid'], ...
    'Position', [1020 100 1100 190]);
set_param([mdl '/Grid'], 'Orientation', 'left');
dumpMask([mdl '/Grid']);
safeSet([mdl '/Grid'], ...
    {'Voltage','Vph','Vrms','V','VoltageAmplitude','PhaseToPhaseVoltage'}, num2str(Vgrid));
safeSet([mdl '/Grid'], {'ShortCircuitLevel'}, '100e6');
safeSet([mdl '/Grid'], {'BaseVoltage'}, num2str(Vgrid));
safeSet([mdl '/Grid'], {'Frequency','Freq','F','f0'}, num2str(Fgrid));
safeSet([mdl '/Grid'], {'PhaseAngle','Phase','Phi','phi0'}, '0');
fprintf('  Grid source added.\n');

%% ========================================================================
%  11.  PWM CONTROL SUBSYSTEM
%  ========================================================================
add_block('simulink/Ports & Subsystems/Subsystem', [mdl '/PWM_Control'], ...
    'Position', [280 310 400 380]);
delete_line([mdl '/PWM_Control'], 'In1/1', 'Out1/1');
delete_block([mdl '/PWM_Control/In1']);
sub = [mdl '/PWM_Control'];

add_block('simulink/Sources/Sine Wave', [sub '/Ref_A'], ...
    'SineType','Time based', 'Amplitude',num2str(ma), ...
    'Frequency',sprintf('2*pi*%g',Fgrid), 'Phase','0', ...
    'SampleTime','0', 'Position',[30 30 90 60]);
add_block('simulink/Sources/Sine Wave', [sub '/Ref_B'], ...
    'SineType','Time based', 'Amplitude',num2str(ma), ...
    'Frequency',sprintf('2*pi*%g',Fgrid), 'Phase','-2*pi/3', ...
    'SampleTime','0', 'Position',[30 100 90 130]);
add_block('simulink/Sources/Sine Wave', [sub '/Ref_C'], ...
    'SineType','Time based', 'Amplitude',num2str(ma), ...
    'Frequency',sprintf('2*pi*%g',Fgrid), 'Phase','2*pi/3', ...
    'SampleTime','0', 'Position',[30 170 90 200]);

Tsw = 1/Fsw;
add_block('simulink/Sources/Repeating Sequence', [sub '/Carrier'], ...
    'rep_seq_t', sprintf('[0 %g %g]', Tsw/2, Tsw), ...
    'rep_seq_y', '[-1 1 -1]', ...
    'Position',  [30 250 100 280]);

yOff = [30 100 170];
phases = {'A','B','C'};
for k = 1:3
    p = phases{k}; y0 = yOff(k);
    add_block('simulink/Logic and Bit Operations/Relational Operator', ...
        [sub '/Cmp_' p], 'Operator','>=', ...
        'Position', [170 y0 210 y0+30]);
    add_block('simulink/Logic and Bit Operations/Logical Operator', ...
        [sub '/Not_' p], 'Operator','NOT', ...
        'Position', [260 y0 300 y0+30]);
end

add_block('simulink/Signal Routing/Mux', [sub '/Mux6'], ...
    'Inputs','6', 'Position', [360 30 365 220]);

% Convert boolean gate signals to double for Universal Bridge
add_block('simulink/Signal Attributes/Data Type Conversion', [sub '/Bool2Dbl'], ...
    'OutDataTypeStr','double', 'Position',[390 105 430 135]);
set_param([sub '/Out1'], 'Position', [460 115 480 135]);

for k = 1:3
    p = phases{k};
    add_line(sub, ['Ref_' p '/1'],  ['Cmp_' p '/1'], 'autorouting','smart');
    add_line(sub, 'Carrier/1',      ['Cmp_' p '/2'], 'autorouting','smart');
    add_line(sub, ['Cmp_' p '/1'],  ['Not_' p '/1'], 'autorouting','smart');
    add_line(sub, ['Cmp_' p '/1'],  ['Mux6/' num2str(2*k-1)], 'autorouting','smart');
    add_line(sub, ['Not_' p '/1'],  ['Mux6/' num2str(2*k)],   'autorouting','smart');
end
add_line(sub, 'Mux6/1',     'Bool2Dbl/1', 'autorouting','smart');
add_line(sub, 'Bool2Dbl/1', 'Out1/1',     'autorouting','smart');
fprintf('  PWM subsystem built.\n');

%% ========================================================================
%  12.  FAULT DETECTION SUBSYSTEM
%  ========================================================================
add_block('simulink/Ports & Subsystems/Subsystem', [mdl '/Fault_Detection'], ...
    'Position', [640 440 810 530]);
fd = [mdl '/Fault_Detection'];
delete_line(fd, 'In1/1', 'Out1/1');
set_param([fd '/In1'],  'Name','Vabc',       'Position',[30 50 50 70]);
set_param([fd '/Out1'], 'Name','Fault_Flag', 'Position',[460 80 480 100]);
add_block('simulink/Sources/In1', [fd '/Iabc'], 'Position',[30 120 50 140]);

add_block('simulink/User-Defined Functions/Fcn', [fd '/V_Mag'], ...
    'Expr','sqrt(u(1)^2 + u(2)^2 + u(3)^2)', ...
    'Position',[120 40 240 70]);
add_block('simulink/User-Defined Functions/Fcn', [fd '/I_Mag'], ...
    'Expr','sqrt(u(1)^2 + u(2)^2 + u(3)^2)', ...
    'Position',[120 110 240 140]);
add_block('simulink/Logic and Bit Operations/Compare To Constant', [fd '/UV_Detect'], ...
    'const',num2str(V_thresh), 'relop','<', 'Position',[300 40 370 70]);
add_block('simulink/Logic and Bit Operations/Compare To Constant', [fd '/OC_Detect'], ...
    'const',num2str(I_thresh), 'relop','>', 'Position',[300 110 370 140]);
add_block('simulink/Logic and Bit Operations/Logical Operator', [fd '/OR_Fault'], ...
    'Operator','OR','Inputs','2', 'Position',[410 65 440 105]);

% Startup blanking: ignore fault during first 3 cycles (50 ms at 60 Hz)
add_block('simulink/Sources/Clock', [fd '/Clock'], 'Position',[310 170 340 190]);
add_block('simulink/Logic and Bit Operations/Compare To Constant', [fd '/Blanking'], ...
    'const','0.05', 'relop','>', 'Position',[360 165 410 195]);
add_block('simulink/Logic and Bit Operations/Logical Operator', [fd '/AND_Gate'], ...
    'Operator','AND','Inputs','2', 'Position',[460 70 490 110]);

add_line(fd, 'Vabc/1',      'V_Mag/1',      'autorouting','smart');
add_line(fd, 'Iabc/1',      'I_Mag/1',      'autorouting','smart');
add_line(fd, 'V_Mag/1',     'UV_Detect/1',  'autorouting','smart');
add_line(fd, 'I_Mag/1',     'OC_Detect/1',  'autorouting','smart');
add_line(fd, 'UV_Detect/1', 'OR_Fault/1',   'autorouting','smart');
add_line(fd, 'OC_Detect/1', 'OR_Fault/2',   'autorouting','smart');
add_line(fd, 'Clock/1',     'Blanking/1',   'autorouting','smart');
add_line(fd, 'OR_Fault/1',  'AND_Gate/1',   'autorouting','smart');
add_line(fd, 'Blanking/1',  'AND_Gate/2',   'autorouting','smart');
add_line(fd, 'AND_Gate/1',  'Fault_Flag/1', 'autorouting','smart');
fprintf('  Fault Detection subsystem built.\n');

%% ========================================================================
%  13.  SCOPES & TO-WORKSPACE
%  ========================================================================
add_block('simulink/Sinks/Scope', [mdl '/Scope_V'], ...
    'NumInputPorts','1', 'Position',[960 300 1010 340]);
add_block('simulink/Sinks/Scope', [mdl '/Scope_I'], ...
    'NumInputPorts','1', 'Position',[960 360 1010 400]);
add_block('simulink/Sinks/Scope', [mdl '/Scope_Fault'], ...
    'NumInputPorts','1', 'Position',[960 460 1020 500]);
add_block('simulink/Sinks/To Workspace', [mdl '/WS_V'], ...
    'VariableName','out_Vpcc', 'SaveFormat','Timeseries', ...
    'Position',[960 420 1030 450]);
add_block('simulink/Sinks/To Workspace', [mdl '/WS_I'], ...
    'VariableName','out_Ipcc', 'SaveFormat','Timeseries', ...
    'Position',[960 520 1030 550]);
fprintf('  Output blocks added.\n');

%% ========================================================================
%  14.  ELECTRICAL CONNECTIONS
%  ========================================================================
fprintf('Connecting electrical ports …\n');

%  Print port names for key blocks (debug aid)
blocks2inspect = {'/DC_Source','/DC_Cap','/Inverter','/L_A','/BRK_A', ...
    '/VI_PCC','/Load','/Grid','/Fault','/Gnd'};
for b = blocks2inspect
    try
        ph = get_param([mdl b{1}],'PortHandles');
        allH = [ph.LConn(:); ph.RConn(:)];
        pn = cell(numel(allH),1);
        for i=1:numel(allH), pn{i} = get_param(allH(i),'Name'); end
        fprintf('  Ports on %s: %s\n', b{1}, strjoin(pn,', '));
    catch
    end
end

% --- Connections that always work (known port names) ---
%  Universal Bridge port layout in R2022b (3 LConn + 2 RConn):
%    LConn1,LConn2,LConn3 = AC outputs (phases A, B, C)  [LEFT side]
%    RConn1 = DC+, RConn2 = DC-                           [RIGHT side]
eConn = {
    'DC_Source/LConn1',   'Inverter/RConn1'    % DC+ → Inverter DC+
    'DC_Source/LConn1',   'DC_Cap/LConn1'      % DC+ → Cap
    'DC_Source/RConn1',   'Inverter/RConn2'    % DC- → Inverter DC-
    'DC_Source/RConn1',   'DC_Cap/RConn1'      % DC- → Cap
    'DC_Source/RConn1',   'Gnd/LConn1'         % DC- → Ground
    'Inverter/LConn1',    'L_A/LConn1'         % AC_A → filter A
    'Inverter/LConn2',    'L_B/LConn1'         % AC_B → filter B
    'Inverter/LConn3',    'L_C/LConn1'         % AC_C → filter C
    'L_A/RConn1',         'BRK_A/LConn1'
    'L_B/RConn1',         'BRK_B/LConn1'
    'L_C/RConn1',         'BRK_C/LConn1'
    'BRK_A/RConn1',       'VI_PCC/LConn1'
    'BRK_B/RConn1',       'VI_PCC/LConn2'
    'BRK_C/RConn1',       'VI_PCC/LConn3'
    'VI_PCC/RConn1',      'Load/LConn1'
    'VI_PCC/RConn2',      'Load/LConn2'
    'VI_PCC/RConn3',      'Load/LConn3'
    'VI_PCC/RConn1',      'Fault/LConn1'
    'VI_PCC/RConn2',      'Fault/LConn2'
    'VI_PCC/RConn3',      'Fault/LConn3'
};
for k = 1:size(eConn,1)
    try
        add_line(mdl, eConn{k,1}, eConn{k,2}, 'autorouting','smart');
    catch ME
        failedConn{end+1} = sprintf('  %s -> %s  (%s)', eConn{k,1}, eConn{k,2}, ME.message); %#ok<AGROW>
    end
end

% --- PORT-HANDLE based connections for VI_PCC -> Grid ------------------
%   The Three-Phase Source port side (LConn vs RConn) varies.
fprintf('Connecting Grid via port handles …\n');
ph_grid = get_param([mdl '/Grid'],   'PortHandles');
ph_vi   = get_param([mdl '/VI_PCC'], 'PortHandles');
% Determine which side Grid ports are on
if numel(ph_grid.LConn) >= 3
    grid_ports = ph_grid.LConn(1:3);
    fprintf('  Grid: using LConn (found %d)\n', numel(ph_grid.LConn));
elseif numel(ph_grid.RConn) >= 3
    grid_ports = ph_grid.RConn(1:3);
    fprintf('  Grid: using RConn (found %d)\n', numel(ph_grid.RConn));
else
    grid_ports = [ph_grid.LConn, ph_grid.RConn];
    grid_ports = grid_ports(1:min(3,end));
    fprintf('  Grid: mixed L/R (%d+%d)\n', numel(ph_grid.LConn), numel(ph_grid.RConn));
end
for gi = 1:min(3, numel(grid_ports))
    try
        add_line(mdl, ph_vi.RConn(gi), grid_ports(gi), 'autorouting','smart');
    catch ME
        failedConn{end+1} = sprintf('  VI_PCC/RConn(%d) -> Grid(%d)  (%s)', gi, gi, ME.message); %#ok<AGROW>
    end
end

%% ========================================================================
%  15.  SIGNAL CONNECTIONS
%  ========================================================================
fprintf('Connecting signal lines …\n');
sigConn = {
    'PWM_Control/1',       'Inverter/1'
    'VI_PCC/1',            'Scope_V/1'
    'VI_PCC/2',            'Scope_I/1'
    'VI_PCC/1',            'WS_V/1'
    'VI_PCC/2',            'WS_I/1'
    'VI_PCC/1',            'Fault_Detection/1'
    'VI_PCC/2',            'Fault_Detection/2'
    'Fault_Detection/1',   'Scope_Fault/1'
};
for k = 1:size(sigConn,1)
    try
        add_line(mdl, sigConn{k,1}, sigConn{k,2}, 'autorouting','smart');
    catch ME
        failedConn{end+1} = sprintf('  %s -> %s  (%s)', sigConn{k,1}, sigConn{k,2}, ME.message); %#ok<AGROW>
    end
end

%% ========================================================================
%  16.  REPORT
%  ========================================================================
if ~isempty(failedConn)
    fprintf('\n--- Connections needing manual wiring (%d) ---\n', numel(failedConn));
    for k = 1:numel(failedConn)
        fprintf('%s\n', failedConn{k});
    end
    fprintf('---\n\n');
else
    fprintf('All connections made successfully!\n');
end

%% ========================================================================
%  17.  SAVE
%  ========================================================================
savePath = fullfile(fileparts(mfilename('fullpath')), '..', 'models', 'GridInverterModel.slx');
save_system(mdl, savePath);
fprintf('\n=======================================================\n');
fprintf('  GridInverterModel saved to:\n  %s\n', savePath);
fprintf('=======================================================\n');
fprintf('  sim(''GridInverterModel'');\n');
fprintf('  open_system(''GridInverterModel/Scope_V'');\n\n');


%% ########################################################################
%  LOCAL FUNCTIONS  (must be at the very end of the script)
%  ########################################################################

function ok = safeSet(blk, candidates, value)
%SAFESET  Try multiple mask parameter names; return true on first success.
    ok = false;
    for c = candidates(:)'
        try
            set_param(blk, c{1}, value);
            ok = true;
            return;
        catch
        end
    end
end

function dumpMask(blk)
%DUMPMASK  Print every mask parameter name and current value (debug aid).
    try
        mn = get_param(blk, 'MaskNames');
        if ~isempty(mn)
            fprintf('  [mask] %s\n', blk);
            for j = 1:numel(mn)
                v = get_param(blk, mn{j});
                if ischar(v)
                    fprintf('    %-30s = %s\n', mn{j}, v);
                else
                    fprintf('    %-30s = [non-char]\n', mn{j});
                end
            end
        end
    catch
    end
end
