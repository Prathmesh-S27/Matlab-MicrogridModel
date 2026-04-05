%% CREATE_MICROGRID_MODEL
%  =========================================================================
%  Microgrid Dynamic Operation Modes — Simulink R2022b
%  Demonstrates five modes:
%    1. Grid-Connected  (0 – 0.10 s)
%    2. Grid Fault      (0.10 – 0.15 s)
%    3. Islanded        (0.15 – 0.25 s)
%    4. Load Step       (0.25 – 0.35 s)
%    5. Reconnection    (0.35 – 0.50 s)
%
%  Components:
%    Solar PV  (800 V DC) + IGBT inverter + RL filter
%    BESS      (900 V DC) + IGBT inverter + RL filter
%    Diesel Gen (480 V, 5 MVA soft source)
%    Grid       (480 V, 100 MVA stiff) + Main CB for islanding
%    Static Load (10 kW) + Switchable Load (5 kW)
%    Three-Phase Fault (ABC-Ground)
%    Islanding Detection / Protection
%
%  Usage:
%    cd('D:\new\SimulinkProject_R2022b')
%    addpath('scripts','data')
%    create_microgrid_model
%  =========================================================================

%% ========================================================================
%  0.  PARAMETERS
%  ========================================================================
mdl = 'MicrogridModel';

% -- PV System --
% ma = 2*Vpeak_phase/Vdc = 2*(480/sqrt(3)*sqrt(2))/800 = 0.98
Vdc_pv   = 800;        Cdc_pv   = 1000e-6;   Rdc_pv  = 0.01;
Lf_pv    = 5e-3;       Rf_pv    = 0.5;        ma_pv   = 0.98;

% -- BESS --
% ma = 2*(480/sqrt(3)*sqrt(2))/900 = 0.871
Vdc_bess = 900;        Cdc_bess = 2200e-6;    Rdc_bess = 0.01;
Lf_bess  = 5e-3;       Rf_bess  = 0.5;        ma_bess  = 0.871;

% -- Diesel Generator --
Vdg = 480;  Fdg = 60;  Scc_dg = 5e6;

% -- Grid --
Vgrid = 480;  Fgrid = 60;  Scc_grid = 100e6;

% -- Loads --
Pload_s = 10e3;  Qload_s = 100;       % static
Pload_d = 5e3;   Qload_d = 50;        % dynamic (switchable)

% -- PWM --
fsw = 10e3;

% -- Simulation --
Ts_sim = 5e-6;   Tfinal = 0.5;

% -- Event timeline --
t_fault  = [0.10 0.13];               % fault on / off (30 ms fault)
t_cbm    = [0.15 0.35];               % CB_Main open / reclose
t_cbdg   = [0.15];                     % CB_DG close (DG starts at islanding)
t_cbl    = [0.25];                     % CB_Load close (load step)

% -- Protection thresholds --
V_thresh = 200;   I_thresh = 800;

failedConn = {};
phases = {'A','B','C'};

fprintf('=== Building MicrogridModel ===\n');

%% ========================================================================
%  1.  CREATE MODEL + POWERGUI
%  ========================================================================
if bdIsLoaded(mdl), close_system(mdl, 0); end
new_system(mdl); open_system(mdl);
set_param(mdl, 'Solver','ode23tb', 'StopTime',num2str(Tfinal), ...
    'MaxStep',num2str(Ts_sim));

add_block('powerlib/powergui', [mdl '/powergui'], 'Position',[20 20 120 70]);
safeSet([mdl '/powergui'], 'SimulationMode', 'Discrete');
safeSet([mdl '/powergui'], 'SampleTime', num2str(Ts_sim));
fprintf('  powergui OK\n');

%% ========================================================================
%  2.  PV SYSTEM  (DC source + cap + ground + inverter)
%  ========================================================================
yPV = 120;
createDCInverter(mdl, 'PV', yPV, Vdc_pv, Cdc_pv, Rdc_pv);
fprintf('  PV DC+Inverter OK\n');

%% ========================================================================
%  3.  BESS  (DC source + cap + ground + inverter)
%  ========================================================================
yBESS = 280;
createDCInverter(mdl, 'BESS', yBESS, Vdc_bess, Cdc_bess, Rdc_bess);
fprintf('  BESS DC+Inverter OK\n');

%% ========================================================================
%  4.  PV OUTPUT FILTERS  (3 x RL)
%  ========================================================================
createPerPhaseRL(mdl, 'PV', yPV, Lf_pv, Rf_pv);
fprintf('  PV filters OK\n');

%% ========================================================================
%  5.  BESS OUTPUT FILTERS  (3 x RL)
%  ========================================================================
createPerPhaseRL(mdl, 'BESS', yBESS, Lf_bess, Rf_bess);
fprintf('  BESS filters OK\n');

%% ========================================================================
%  6.  DIESEL GENERATOR  (Three-Phase Source, soft impedance)
%  ========================================================================
yDG = 420;
add_block('powerlib/Electrical Sources/Three-Phase Source', [mdl '/DG'], ...
    'Position', [350 yDG 430 yDG+60]);
safeSet([mdl '/DG'], 'Voltage', num2str(Vdg));
safeSet([mdl '/DG'], 'Frequency', num2str(Fdg));
safeSet([mdl '/DG'], 'PhaseAngle', '0');
safeSet([mdl '/DG'], 'ShortCircuitLevel', num2str(Scc_dg));
safeSet([mdl '/DG'], 'BaseVoltage', num2str(Vdg));

% DG breakers — initially OPEN, close at islanding (t=0.15 s)
createDGBreakers(mdl, 'CBDG', 550, yDG, 0, sprintf('[%g]', t_cbdg(1)));
fprintf('  DG + CB_DG OK\n');

%% ========================================================================
%  7.  VI_PCC  (Three-Phase V-I Measurement — central bus hub)
%  ========================================================================
yVI = 450;
add_block('powerlib/Measurements/Three-Phase V-I Measurement', ...
    [mdl '/VI_PCC'], 'Position', [900 yVI 1010 yVI+90]);
safeSet([mdl '/VI_PCC'], 'VoltageMeasurement', 'phase-to-ground');
safeSet([mdl '/VI_PCC'], 'CurrentMeasurement', 'yes');
fprintf('  VI_PCC OK\n');

%% ========================================================================
%  8.  GRID + MAIN CIRCUIT BREAKER  (CB_Main: opens at islanding)
%  ========================================================================
yGrid = 580;
add_block('powerlib/Electrical Sources/Three-Phase Source', [mdl '/Grid'], ...
    'Position', [1450 yGrid 1530 yGrid+80], 'Orientation','left');
safeSet([mdl '/Grid'], 'Voltage', num2str(Vgrid));
safeSet([mdl '/Grid'], 'Frequency', num2str(Fgrid));
safeSet([mdl '/Grid'], 'PhaseAngle', '0');
safeSet([mdl '/Grid'], 'ShortCircuitLevel', num2str(Scc_grid));
safeSet([mdl '/Grid'], 'BaseVoltage', num2str(Vgrid));

createPerPhaseCB(mdl, 'CBM', 1200, yGrid, 1, ...
    sprintf('[%g %g]', t_cbm(1), t_cbm(2)));
fprintf('  Grid + CB_Main OK\n');

%% ========================================================================
%  9.  STATIC LOAD  (10 kW)
%  ========================================================================
yLS = 310;
add_block('powerlib/Elements/Three-Phase Series RLC Load', [mdl '/Load_S'], ...
    'Position', [1150 yLS 1230 yLS+60]);
safeSet([mdl '/Load_S'], 'NominalVoltage', num2str(Vgrid));
safeSet([mdl '/Load_S'], 'NominalFrequency', num2str(Fgrid));
safeSet([mdl '/Load_S'], 'ActivePower', num2str(Pload_s));
safeSet([mdl '/Load_S'], 'InductivePower', num2str(Qload_s));
safeSet([mdl '/Load_S'], 'CapacitivePower', '0');
fprintf('  Static load OK\n');

%% ========================================================================
%  10.  DYNAMIC LOAD + LOAD BREAKER  (CB_Load: closes at load step)
%  ========================================================================
yDyn = 740;
add_block('powerlib/Elements/Three-Phase Series RLC Load', [mdl '/Load_D'], ...
    'Position', [1400 yDyn 1480 yDyn+60]);
safeSet([mdl '/Load_D'], 'NominalVoltage', num2str(Vgrid));
safeSet([mdl '/Load_D'], 'NominalFrequency', num2str(Fgrid));
safeSet([mdl '/Load_D'], 'ActivePower', num2str(Pload_d));
safeSet([mdl '/Load_D'], 'InductivePower', num2str(Qload_d));
safeSet([mdl '/Load_D'], 'CapacitivePower', '0');

createPerPhaseCB(mdl, 'CBL', 1200, yDyn, 0, sprintf('[%g]', t_cbl(1)));
fprintf('  Dynamic load + CB_Load OK\n');

%% ========================================================================
%  11.  THREE-PHASE FAULT
%  ========================================================================
yFault = 200;
faultPaths = {'powerlib/Elements/Three-Phase Fault', ...
              'powerlib/Three-Phase/Three-Phase Fault'};
for fp = faultPaths
    try add_block(fp{1}, [mdl '/Fault'], 'Position',[1150 yFault 1230 yFault+60]);
        break; catch; end
end
safeSet([mdl '/Fault'], 'FaultA', 'on');
safeSet([mdl '/Fault'], 'FaultB', 'on');
safeSet([mdl '/Fault'], 'FaultC', 'on');
safeSet([mdl '/Fault'], 'GroundFault', 'on');
safeSet([mdl '/Fault'], 'FaultResistance', '0.1');
safeSet([mdl '/Fault'], 'GroundResistance', '0.1');
safeSet([mdl '/Fault'], 'SwitchTimes', sprintf('[%g %g]', t_fault(1), t_fault(2)));
fprintf('  Fault OK\n');

%% ========================================================================
%  12.  PWM SUBSYSTEMS  (SPWM for PV and BESS inverters)
%  ========================================================================
buildPWM(mdl, 'PWM_PV',   [310 yPV+200  430 yPV+270],  ma_pv,   Fgrid, fsw);
buildPWM(mdl, 'PWM_BESS', [310 yBESS+200 430 yBESS+270], ma_bess, Fgrid, fsw);
fprintf('  PWM subsystems OK\n');

%% ========================================================================
%  13.  PROTECTION / ISLANDING DETECTION
%  ========================================================================
buildProtection(mdl, 'Protection', [700 700 870 790], V_thresh, I_thresh);
fprintf('  Protection OK\n');

%% ========================================================================
%  14.  SCOPES & TO-WORKSPACE
%  ========================================================================
add_block('simulink/Sinks/Scope', [mdl '/Scope_V'], ...
    'NumInputPorts','1','Position',[1200 450 1250 490]);
add_block('simulink/Sinks/Scope', [mdl '/Scope_I'], ...
    'NumInputPorts','1','Position',[1200 510 1250 550]);
add_block('simulink/Sinks/Scope', [mdl '/Scope_Fault'], ...
    'NumInputPorts','1','Position',[1050 710 1120 750]);
add_block('simulink/Sinks/To Workspace', [mdl '/WS_V'], ...
    'VariableName','out_Vpcc','SaveFormat','Timeseries', ...
    'Position',[1200 570 1270 600]);
add_block('simulink/Sinks/To Workspace', [mdl '/WS_I'], ...
    'VariableName','out_Ipcc','SaveFormat','Timeseries', ...
    'Position',[1200 620 1270 650]);
fprintf('  Scopes OK\n');

%% ========================================================================
%  15.  ELECTRICAL CONNECTIONS — AC: Inverters → Filters
%  ========================================================================
fprintf('Connecting electrical ports …\n');

% PV Inverter AC → PV Filters
for k = 1:3
    failedConn = tryConn(mdl, ...
        sprintf('Inv_PV/LConn%d', k), ...
        sprintf('L_PV_%s/LConn1', phases{k}), failedConn);
end

% BESS Inverter AC → BESS Filters
for k = 1:3
    failedConn = tryConn(mdl, ...
        sprintf('Inv_BESS/LConn%d', k), ...
        sprintf('L_BESS_%s/LConn1', phases{k}), failedConn);
end

%% ========================================================================
%  16.  ELECTRICAL CONNECTIONS — AC Source side → VI_PCC LConn
%       PV filters, BESS filters, DG → all feed into VI_PCC LConn
%  ========================================================================

% PV Filters → VI_PCC (first connections to LConn)
for k = 1:3
    failedConn = tryConn(mdl, ...
        sprintf('L_PV_%s/RConn1', phases{k}), ...
        sprintf('VI_PCC/LConn%d', k), failedConn);
end

% BESS Filters → VI_PCC (branches on LConn)
for k = 1:3
    failedConn = tryConn(mdl, ...
        sprintf('L_BESS_%s/RConn1', phases{k}), ...
        sprintf('VI_PCC/LConn%d', k), failedConn);
end

% DG → CB_DG (port-handle connection)
ph_dg = get_param([mdl '/DG'], 'PortHandles');
if numel(ph_dg.LConn) >= 3
    dg_ports = ph_dg.LConn(1:3);
elseif numel(ph_dg.RConn) >= 3
    dg_ports = ph_dg.RConn(1:3);
else
    dg_ports = [ph_dg.LConn, ph_dg.RConn];
    dg_ports = dg_ports(1:min(3,end));
end
for k = 1:min(3, numel(dg_ports))
    try
        ph_cbdg = get_param([mdl '/CBDG_' phases{k}], 'PortHandles');
        add_line(mdl, dg_ports(k), ph_cbdg.LConn(1), 'autorouting','smart');
    catch ME
        failedConn{end+1} = sprintf('DG(%d)→CBDG_%s: %s', k, phases{k}, ME.message);
    end
end

% CB_DG → VI_PCC (branches on LConn)
ph_vi = get_param([mdl '/VI_PCC'], 'PortHandles');
for k = 1:3
    try
        ph_cbdg = get_param([mdl '/CBDG_' phases{k}], 'PortHandles');
        add_line(mdl, ph_cbdg.RConn(1), ph_vi.LConn(k), 'autorouting','smart');
    catch ME
        failedConn{end+1} = sprintf('CBDG_%s→VI_PCC/LConn%d: %s', phases{k}, k, ME.message);
    end
end

%% ========================================================================
%  17.  ELECTRICAL CONNECTIONS — AC Load/Grid side → VI_PCC RConn
%       Load_S, CB_Main, CB_Load, Fault → all from VI_PCC RConn
%  ========================================================================

% VI_PCC → Static Load (first connections to RConn)
for k = 1:3
    failedConn = tryConn(mdl, ...
        sprintf('VI_PCC/RConn%d', k), ...
        sprintf('Load_S/LConn%d', k), failedConn);
end

% VI_PCC → CB_Main (branches on RConn)
for k = 1:3
    failedConn = tryConn(mdl, ...
        sprintf('VI_PCC/RConn%d', k), ...
        sprintf('CBM_%s/LConn1', phases{k}), failedConn);
end

% CB_Main → Grid (port-handle)
ph_grid = get_param([mdl '/Grid'], 'PortHandles');
if numel(ph_grid.LConn) >= 3
    grid_ports = ph_grid.LConn(1:3);
elseif numel(ph_grid.RConn) >= 3
    grid_ports = ph_grid.RConn(1:3);
else
    grid_ports = [ph_grid.LConn, ph_grid.RConn];
    grid_ports = grid_ports(1:min(3,end));
end
for k = 1:3
    try
        ph_cbm = get_param([mdl '/CBM_' phases{k}], 'PortHandles');
        add_line(mdl, ph_cbm.RConn(1), grid_ports(k), 'autorouting','smart');
    catch ME
        failedConn{end+1} = sprintf('CBM_%s→Grid(%d): %s', phases{k}, k, ME.message);
    end
end

% VI_PCC → CB_Load (branches on RConn)
for k = 1:3
    failedConn = tryConn(mdl, ...
        sprintf('VI_PCC/RConn%d', k), ...
        sprintf('CBL_%s/LConn1', phases{k}), failedConn);
end

% CB_Load → Dynamic Load
for k = 1:3
    failedConn = tryConn(mdl, ...
        sprintf('CBL_%s/RConn1', phases{k}), ...
        sprintf('Load_D/LConn%d', k), failedConn);
end

% VI_PCC → Fault (branches on RConn)
for k = 1:3
    failedConn = tryConn(mdl, ...
        sprintf('VI_PCC/RConn%d', k), ...
        sprintf('Fault/LConn%d', k), failedConn);
end

%% ========================================================================
%  18.  SIGNAL CONNECTIONS
%  ========================================================================
fprintf('Connecting signal lines …\n');
sigConn = {
    'PWM_PV/1',       'Inv_PV/1'
    'PWM_BESS/1',     'Inv_BESS/1'
    'VI_PCC/1',        'Scope_V/1'
    'VI_PCC/2',        'Scope_I/1'
    'VI_PCC/1',        'WS_V/1'
    'VI_PCC/2',        'WS_I/1'
    'VI_PCC/1',        'Protection/1'
    'VI_PCC/2',        'Protection/2'
    'Protection/1',    'Scope_Fault/1'
};
for k = 1:size(sigConn,1)
    failedConn = tryConn(mdl, sigConn{k,1}, sigConn{k,2}, failedConn);
end

%% ========================================================================
%  19.  REPORT + SAVE
%  ========================================================================
if ~isempty(failedConn)
    fprintf('\n--- Connections needing manual wiring (%d) ---\n', numel(failedConn));
    for k = 1:numel(failedConn)
        fprintf('  %s\n', failedConn{k});
    end
    fprintf('---\n\n');
else
    fprintf('\nAll connections made successfully!\n');
end

savePath = fullfile(fileparts(mfilename('fullpath')), '..', 'models', 'MicrogridModel.slx');
save_system(mdl, savePath);
fprintf('\n=======================================================\n');
fprintf('  MicrogridModel saved to:\n  %s\n', savePath);
fprintf('=======================================================\n');
fprintf('  Timeline:\n');
fprintf('    0.00-0.10 s  Grid-Connected (steady state)\n');
fprintf('    0.10-0.13 s  Three-Phase Fault (30 ms, Rf=0.1 Ohm)\n');
fprintf('    0.13-0.15 s  Fault cleared, pre-islanding\n');
fprintf('    0.15 s        CB_Main opens + CB_DG closes → Islanded\n');
fprintf('    0.15-0.25 s  Islanded (PV + BESS + DG supply load)\n');
fprintf('    0.25 s        Load step (+5 kW dynamic load)\n');
fprintf('    0.25-0.35 s  Islanded with increased load\n');
fprintf('    0.35 s        CB_Main recloses → Grid-Connected\n');
fprintf('    0.35-0.50 s  Grid-connected restored\n');
fprintf('\n  Run:  sim(''MicrogridModel'');\n');
fprintf('  View: open_system(''MicrogridModel/Scope_V'');\n\n');


%% ########################################################################
%  LOCAL FUNCTIONS  (must be at the very end of the script)
%  ########################################################################

function ok = safeSet(blk, candidates, value)
%SAFESET  Try one or more mask parameter names; return true on first hit.
    if ischar(candidates), candidates = {candidates}; end
    ok = false;
    for c = candidates(:)'
        try set_param(blk, c{1}, value); ok = true; return; catch; end
    end
end

function failedConn = tryConn(mdl, src, dst, failedConn)
%TRYCONN  add_line with error capture.
    try
        add_line(mdl, src, dst, 'autorouting','smart');
    catch ME
        failedConn{end+1} = sprintf('%s → %s: %s', src, dst, ME.message);
    end
end

% =========================================================================
%  createDCInverter — DC voltage source + RC cap + Universal Bridge
%  DC bus floats — system ground comes from Grid/DG grounded neutrals.
%  This eliminates DC offset in AC-side measurements.
% =========================================================================
function createDCInverter(mdl, prefix, yBase, Vdc, Cdc, Rdc)
    dc  = ['DC_'  prefix];
    cap = ['Cap_' prefix];
    inv = ['Inv_' prefix];

    % DC Voltage Source
    add_block('powerlib/Electrical Sources/DC Voltage Source', ...
        [mdl '/' dc], 'Position',[50 yBase 90 yBase+60]);
    safeSet([mdl '/' dc], 'Amplitude', num2str(Vdc));

    % DC bus capacitor (RC branch — R breaks V-source || C constraint)
    add_block('powerlib/Elements/Series RLC Branch', ...
        [mdl '/' cap], 'Position',[170 yBase 210 yBase+60]);
    safeSet([mdl '/' cap], 'BranchType', 'RC');
    safeSet([mdl '/' cap], 'Resistance', num2str(Rdc));
    safeSet([mdl '/' cap], 'Capacitance', num2str(Cdc));

    % NO individual ground — DC bus floats.
    % System ground is provided by Grid/DG grounded-Y neutral.

    % Universal Bridge (3-arm IGBT/Diodes)
    %   LConn1/2/3 = AC outputs (A,B,C)    RConn1/2 = DC+/DC-
    add_block('powerlib/Power Electronics/Universal Bridge', ...
        [mdl '/' inv], 'Position',[310 yBase-10 390 yBase+70]);
    safeSet([mdl '/' inv], 'Arms', '3');
    safeSet([mdl '/' inv], 'Device', 'IGBT / Diodes');
    safeSet([mdl '/' inv], 'Ron', '1e-3');
    safeSet([mdl '/' inv], 'SnubberResistance', '1e5');
    safeSet([mdl '/' inv], 'SnubberCapacitance', 'inf');

    % DC-side wiring (no ground connection)
    add_line(mdl, [dc '/LConn1'], [inv '/RConn1'], 'autorouting','smart');  % DC+
    add_line(mdl, [dc '/LConn1'], [cap '/LConn1'], 'autorouting','smart');  % Cap+
    add_line(mdl, [dc '/RConn1'], [inv '/RConn2'], 'autorouting','smart');  % DC-
    add_line(mdl, [dc '/RConn1'], [cap '/RConn1'], 'autorouting','smart');  % Cap-
end

% =========================================================================
%  createPerPhaseRL — 3 Series RLC branches (RL) for a filter bank
% =========================================================================
function createPerPhaseRL(mdl, prefix, yBase, L, R)
    phases = {'A','B','C'};
    xPos = [500 620 740];
    for k = 1:3
        nm = ['L_' prefix '_' phases{k}];
        add_block('powerlib/Elements/Series RLC Branch', [mdl '/' nm], ...
            'Position',[xPos(k) yBase+5 xPos(k)+50 yBase+55]);
        safeSet([mdl '/' nm], 'BranchType', 'RL');
        safeSet([mdl '/' nm], 'Resistance', num2str(R));
        safeSet([mdl '/' nm], 'Inductance', num2str(L));
    end
end

% =========================================================================
%  createDGBreakers — 3 Breakers for DG (between DG and VI_PCC)
% =========================================================================
function createDGBreakers(mdl, prefix, xBase, yBase, initState, switchTimes)
    phases = {'A','B','C'};
    yOff = [0 30 60];
    for k = 1:3
        nm = [prefix '_' phases{k}];
        add_block('powerlib/Elements/Breaker', [mdl '/' nm], ...
            'Position',[xBase yBase+yOff(k) xBase+60 yBase+yOff(k)+40]);
        safeSet([mdl '/' nm], 'InitialState', num2str(initState));
        safeSet([mdl '/' nm], 'External', 'off');
        safeSet([mdl '/' nm], 'SwitchingTimes', switchTimes);
        safeSet([mdl '/' nm], 'BreakerResistance', '0.01');
        safeSet([mdl '/' nm], 'SnubberResistance', '1e6');
        safeSet([mdl '/' nm], 'SnubberCapacitance', 'inf');
    end
end

% =========================================================================
%  createPerPhaseCB — 3 Breakers with snubbers
% =========================================================================
function createPerPhaseCB(mdl, prefix, xBase, yBase, initState, switchTimes)
    phases = {'A','B','C'};
    yOff = [0 50 100];
    for k = 1:3
        nm = [prefix '_' phases{k}];
        add_block('powerlib/Elements/Breaker', [mdl '/' nm], ...
            'Position',[xBase yBase+yOff(k) xBase+60 yBase+yOff(k)+40]);
        safeSet([mdl '/' nm], 'InitialState', num2str(initState));
        safeSet([mdl '/' nm], 'External', 'off');
        safeSet([mdl '/' nm], 'SwitchingTimes', switchTimes);
        safeSet([mdl '/' nm], 'BreakerResistance', '0.01');
        safeSet([mdl '/' nm], 'SnubberResistance', '1e6');
        safeSet([mdl '/' nm], 'SnubberCapacitance', 'inf');
    end
end

% =========================================================================
%  buildPWM — SPWM subsystem with Bool-to-Double conversion
% =========================================================================
function buildPWM(mdl, subsysName, pos, ma, fgrid, fsw)
    sub = [mdl '/' subsysName];
    add_block('simulink/Ports & Subsystems/Subsystem', sub, 'Position', pos);
    delete_line(sub, 'In1/1', 'Out1/1');
    delete_block([sub '/In1']);

    Tsw = 1/fsw;

    % Three-phase sinusoidal references
    phaseShift = {'0', '-2*pi/3', '2*pi/3'};
    yRef = [30 100 170];
    for k = 1:3
        add_block('simulink/Sources/Sine Wave', ...
            [sub '/Ref_' char('A'+k-1)], ...
            'SineType','Time based', ...
            'Amplitude', num2str(ma), ...
            'Frequency', sprintf('2*pi*%g', fgrid), ...
            'Phase', phaseShift{k}, ...
            'SampleTime', '0', ...
            'Position', [30 yRef(k) 90 yRef(k)+30]);
    end

    % Triangular carrier
    add_block('simulink/Sources/Repeating Sequence', [sub '/Carrier'], ...
        'rep_seq_t', sprintf('[0 %g %g]', Tsw/2, Tsw), ...
        'rep_seq_y', '[-1 1 -1]', ...
        'Position', [30 250 100 280]);

    % Comparators + NOT gates
    yOff = [30 100 170];
    for k = 1:3
        p = char('A'+k-1); y0 = yOff(k);
        add_block('simulink/Logic and Bit Operations/Relational Operator', ...
            [sub '/Cmp_' p], 'Operator','>=', 'Position',[170 y0 210 y0+30]);
        add_block('simulink/Logic and Bit Operations/Logical Operator', ...
            [sub '/Not_' p], 'Operator','NOT', 'Position',[260 y0 300 y0+30]);
    end

    % Mux (6 inputs) + Bool→Double + Output
    add_block('simulink/Signal Routing/Mux', [sub '/Mux6'], ...
        'Inputs','6', 'Position',[360 30 365 220]);
    add_block('simulink/Signal Attributes/Data Type Conversion', [sub '/Bool2Dbl'], ...
        'OutDataTypeStr','double', 'Position',[390 105 430 135]);
    set_param([sub '/Out1'], 'Position',[460 115 480 135]);

    % Internal wiring
    for k = 1:3
        p = char('A'+k-1);
        add_line(sub, ['Ref_' p '/1'],  ['Cmp_' p '/1'], 'autorouting','smart');
        add_line(sub, 'Carrier/1',      ['Cmp_' p '/2'], 'autorouting','smart');
        add_line(sub, ['Cmp_' p '/1'],  ['Not_' p '/1'], 'autorouting','smart');
        add_line(sub, ['Cmp_' p '/1'],  ['Mux6/' num2str(2*k-1)], 'autorouting','smart');
        add_line(sub, ['Not_' p '/1'],  ['Mux6/' num2str(2*k)],   'autorouting','smart');
    end
    add_line(sub, 'Mux6/1',     'Bool2Dbl/1', 'autorouting','smart');
    add_line(sub, 'Bool2Dbl/1', 'Out1/1',     'autorouting','smart');
end

% =========================================================================
%  buildProtection — UV + OC detection with startup blanking
% =========================================================================
function buildProtection(mdl, subsysName, pos, V_thresh, I_thresh)
    sub = [mdl '/' subsysName];
    add_block('simulink/Ports & Subsystems/Subsystem', sub, 'Position', pos);
    delete_line(sub, 'In1/1', 'Out1/1');
    set_param([sub '/In1'],  'Name','Vabc', 'Position',[30 50 50 70]);
    set_param([sub '/Out1'], 'Name','Trip', 'Position',[520 80 540 100]);
    add_block('simulink/Sources/In1', [sub '/Iabc'], 'Position',[30 120 50 140]);

    % Voltage & current magnitude
    add_block('simulink/User-Defined Functions/Fcn', [sub '/V_Mag'], ...
        'Expr','sqrt(u(1)^2+u(2)^2+u(3)^2)', 'Position',[120 40 240 70]);
    add_block('simulink/User-Defined Functions/Fcn', [sub '/I_Mag'], ...
        'Expr','sqrt(u(1)^2+u(2)^2+u(3)^2)', 'Position',[120 110 240 140]);

    % Threshold comparisons
    add_block('simulink/Logic and Bit Operations/Compare To Constant', [sub '/UV'], ...
        'const',num2str(V_thresh), 'relop','<', 'Position',[300 40 370 70]);
    add_block('simulink/Logic and Bit Operations/Compare To Constant', [sub '/OC'], ...
        'const',num2str(I_thresh), 'relop','>', 'Position',[300 110 370 140]);
    add_block('simulink/Logic and Bit Operations/Logical Operator', [sub '/OR1'], ...
        'Operator','OR', 'Inputs','2', 'Position',[410 65 440 105]);

    % Startup blanking (ignore first 50 ms)
    add_block('simulink/Sources/Clock', [sub '/Clock'], 'Position',[310 170 340 190]);
    add_block('simulink/Logic and Bit Operations/Compare To Constant', [sub '/Blank'], ...
        'const','0.05', 'relop','>', 'Position',[370 165 420 195]);
    add_block('simulink/Logic and Bit Operations/Logical Operator', [sub '/AND1'], ...
        'Operator','AND', 'Inputs','2', 'Position',[470 70 500 110]);

    % Internal wiring
    add_line(sub, 'Vabc/1',  'V_Mag/1', 'autorouting','smart');
    add_line(sub, 'Iabc/1',  'I_Mag/1', 'autorouting','smart');
    add_line(sub, 'V_Mag/1', 'UV/1',    'autorouting','smart');
    add_line(sub, 'I_Mag/1', 'OC/1',    'autorouting','smart');
    add_line(sub, 'UV/1',    'OR1/1',   'autorouting','smart');
    add_line(sub, 'OC/1',    'OR1/2',   'autorouting','smart');
    add_line(sub, 'Clock/1', 'Blank/1', 'autorouting','smart');
    add_line(sub, 'OR1/1',   'AND1/1',  'autorouting','smart');
    add_line(sub, 'Blank/1', 'AND1/2',  'autorouting','smart');
    add_line(sub, 'AND1/1',  'Trip/1',  'autorouting','smart');
end
