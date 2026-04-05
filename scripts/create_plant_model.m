%% CREATE_PLANT_MODEL  Build a reusable Plant sub-model (Model Reference)
%  Creates: models/PlantModel.slx
%
%  Exact block names / library paths for MATLAB R2022b
%
%  This model is referenced by MainModel via the 'Model' block.

modelName = 'PlantModel';
if bdIsLoaded(modelName), close_system(modelName, 0); end
new_system(modelName, 'Model');
open_system(modelName);

%% Solver
cs = getActiveConfigSet(modelName);
set_param(cs, 'Solver',    'ode4');
set_param(cs, 'FixedStep', 'Ts');
set_param(cs, 'StopTime',  'Tfinal');

%% Inport / Outport
add_block('simulink/Sources/In1', [modelName '/u'], 'Position', [30 95 50 115]);
add_block('simulink/Sinks/Out1',  [modelName '/y'], 'Position', [550 95 570 115]);

%% Transfer Function (2nd order plant)
add_block('simulink/Continuous/Transfer Fcn', ...
    [modelName '/G_plant'], ...
    'Numerator',   '[plant_params.num]', ...
    'Denominator', '[plant_params.den]', ...
    'Position',    [150 80 280 130]);

%% Transport Delay
add_block('simulink/Continuous/Transport Delay', ...
    [modelName '/Delay1'], ...
    'DelayTime', '0.01', ...
    'Position',  [340 80 420 130]);

%% Saturation (actuator limits)
add_block('simulink/Discontinuities/Saturation', ...
    [modelName '/Actuator_Sat'], ...
    'UpperLimit', '10', ...
    'LowerLimit', '-10', ...
    'Position',   [90 80 130 130]);

%% Connections
add_line(modelName, 'u/1',            'Actuator_Sat/1', 'autorouting','smart');
add_line(modelName, 'Actuator_Sat/1', 'G_plant/1',     'autorouting','smart');
add_line(modelName, 'G_plant/1',      'Delay1/1',      'autorouting','smart');
add_line(modelName, 'Delay1/1',       'y/1',           'autorouting','smart');

%% Save
savePath = fullfile(fileparts(mfilename('fullpath')), '..', 'models', 'PlantModel.slx');
save_system(modelName, savePath);
fprintf('PlantModel saved to: %s\n', savePath);
