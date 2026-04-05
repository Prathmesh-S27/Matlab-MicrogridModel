%% PROJECT_STARTUP  Startup script for SimulinkProject_R2022b
%  Runs automatically when the Simulink project opens.
%  Compatible with MATLAB R2022b
%
%  Copyright 2026 - SimulinkProject_R2022b

%% ---- Identify project root ------------------------------------------------
projectRoot = fileparts(mfilename('fullpath'));
projectRoot = fileparts(projectRoot);                % go up from /scripts

%% ---- Add folders to MATLAB path -------------------------------------------
addpath(fullfile(projectRoot, 'models'));
addpath(fullfile(projectRoot, 'scripts'));
addpath(fullfile(projectRoot, 'data'));
addpath(fullfile(projectRoot, 'libraries'));
addpath(fullfile(projectRoot, 'utilities'));
addpath(fullfile(projectRoot, 'bus_definitions'));
addpath(fullfile(projectRoot, 'signal_definitions'));
addpath(fullfile(projectRoot, 'callbacks'));
addpath(fullfile(projectRoot, 'tests'));

%% ---- Set work folder for generated code / cache ---------------------------
try
    Simulink.fileGenControl('set', ...
        'CacheFolder', fullfile(projectRoot, 'work'), ...
        'CodeGenFolder', fullfile(projectRoot, 'work'));
catch
    % Simulink not loaded yet – will be set when a model is opened
end

%% ---- Load base-workspace data ---------------------------------------------
run(fullfile(projectRoot, 'data', 'model_parameters.m'));
run(fullfile(projectRoot, 'data', 'simulation_config.m'));

%% ---- Load bus definitions --------------------------------------------------
run(fullfile(projectRoot, 'bus_definitions', 'bus_definitions.m'));

%% ---- Load signal definitions -----------------------------------------------
run(fullfile(projectRoot, 'signal_definitions', 'signal_definitions.m'));

%% ---- Display confirmation --------------------------------------------------
fprintf('=======================================================\n');
fprintf('  SimulinkProject_R2022b  –  Project STARTED\n');
fprintf('  MATLAB %s\n', version);
fprintf('  Root : %s\n', projectRoot);
fprintf('=======================================================\n');
