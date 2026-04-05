%% SIGNAL_DEFINITIONS  Define Simulink.Signal objects & enumerations
%  Loaded automatically by project_startup.m
%  Compatible with MATLAB R2022b

%% ---- Named Signals (Simulink.Signal) ------------------------------------

sig_reference = Simulink.Signal;
sig_reference.Description  = 'Reference / setpoint signal';
sig_reference.DataType     = 'double';
sig_reference.Dimensions   = 1;
sig_reference.Complexity   = 'real';
sig_reference.SamplingMode = 'Sample based';
sig_reference.InitialValue = '0';

sig_plant_output = Simulink.Signal;
sig_plant_output.Description  = 'Plant measured output';
sig_plant_output.DataType     = 'double';
sig_plant_output.Dimensions   = 1;
sig_plant_output.Complexity   = 'real';
sig_plant_output.SamplingMode = 'Sample based';
sig_plant_output.InitialValue = '0';

sig_control_effort = Simulink.Signal;
sig_control_effort.Description  = 'Controller output / actuator command';
sig_control_effort.DataType     = 'double';
sig_control_effort.Dimensions   = 1;
sig_control_effort.Complexity   = 'real';
sig_control_effort.SamplingMode = 'Sample based';
sig_control_effort.InitialValue = '0';

sig_error = Simulink.Signal;
sig_error.Description  = 'Tracking error (ref - output)';
sig_error.DataType     = 'double';
sig_error.Dimensions   = 1;
sig_error.Complexity   = 'real';
sig_error.SamplingMode = 'Sample based';
sig_error.InitialValue = '0';

%% ---- Assign to base workspace -------------------------------------------
assignin('base', 'sig_reference',      sig_reference);
assignin('base', 'sig_plant_output',   sig_plant_output);
assignin('base', 'sig_control_effort', sig_control_effort);
assignin('base', 'sig_error',          sig_error);

fprintf('  [signal_definitions] Loaded: sig_reference, sig_plant_output, sig_control_effort, sig_error\n');
