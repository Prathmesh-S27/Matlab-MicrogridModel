%% CREATE_CONTROLLER_MODEL  Build a Controller sub-model (PID + Anti-Windup)
%  Creates: models/ControllerModel.slx
%
%  Exact block names / library paths for MATLAB R2022b

modelName = 'ControllerModel';
if bdIsLoaded(modelName), close_system(modelName, 0); end
new_system(modelName, 'Model');
open_system(modelName);

%% Solver
cs = getActiveConfigSet(modelName);
set_param(cs, 'Solver',    'ode4');
set_param(cs, 'FixedStep', 'Ts');
set_param(cs, 'StopTime',  'Tfinal');

%% Ports
add_block('simulink/Sources/In1', [modelName '/error'],     'Position',[30  50  50  70]);
add_block('simulink/Sources/In1', [modelName '/error_dot'], 'Position',[30 150  50 170]);
add_block('simulink/Sinks/Out1',  [modelName '/ctrl_out'],  'Position',[600 95 620 115]);

%% PID Controller block
add_block('simulink/Continuous/PID Controller', ...
    [modelName '/PID'], ...
    'P',  'ctrl_params.Kp', ...
    'I',  'ctrl_params.Ki', ...
    'D',  'ctrl_params.Kd', ...
    'N',  '100', ...
    'Position', [200 40 310 100]);

%% Anti-windup Saturation
add_block('simulink/Discontinuities/Saturation', ...
    [modelName '/AW_Sat'], ...
    'UpperLimit', '10', ...
    'LowerLimit', '-10', ...
    'Position',   [380 55 430 95]);

%% Gain for derivative path
add_block('simulink/Math Operations/Gain', ...
    [modelName '/Kd_Gain'], ...
    'Gain',     'ctrl_params.Kd', ...
    'Position', [200 140 260 180]);

%% Sum
add_block('simulink/Math Operations/Sum', ...
    [modelName '/Sum_Ctrl'], ...
    'Inputs',   '++', ...
    'Position', [490 80 520 120]);

%% Connections
add_line(modelName, 'error/1',    'PID/1',      'autorouting','smart');
add_line(modelName, 'PID/1',      'AW_Sat/1',   'autorouting','smart');
add_line(modelName, 'error_dot/1','Kd_Gain/1',  'autorouting','smart');
add_line(modelName, 'AW_Sat/1',   'Sum_Ctrl/1', 'autorouting','smart');
add_line(modelName, 'Kd_Gain/1',  'Sum_Ctrl/2', 'autorouting','smart');
add_line(modelName, 'Sum_Ctrl/1', 'ctrl_out/1', 'autorouting','smart');

%% Save
savePath = fullfile(fileparts(mfilename('fullpath')), '..', 'models', 'ControllerModel.slx');
save_system(modelName, savePath);
fprintf('ControllerModel saved to: %s\n', savePath);
