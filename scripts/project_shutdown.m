%% PROJECT_SHUTDOWN  Shutdown script for SimulinkProject_R2022b
%  Runs automatically when the Simulink project closes.
%  Compatible with MATLAB R2022b

%% ---- Identify project root ------------------------------------------------
projectRoot = fileparts(mfilename('fullpath'));
projectRoot = fileparts(projectRoot);

%% ---- Remove project folders from MATLAB path ------------------------------
rmpath(fullfile(projectRoot, 'models'));
rmpath(fullfile(projectRoot, 'scripts'));
rmpath(fullfile(projectRoot, 'data'));
rmpath(fullfile(projectRoot, 'libraries'));
rmpath(fullfile(projectRoot, 'utilities'));
rmpath(fullfile(projectRoot, 'bus_definitions'));
rmpath(fullfile(projectRoot, 'signal_definitions'));
rmpath(fullfile(projectRoot, 'callbacks'));
rmpath(fullfile(projectRoot, 'tests'));

%% ---- Reset code-gen folders ------------------------------------------------
Simulink.fileGenControl('reset');

%% ---- Clear workspace variables loaded by startup ---------------------------
clear Ts Tfinal plant_params ctrl_params sim_config;

fprintf('=======================================================\n');
fprintf('  SimulinkProject_R2022b  –  Project CLOSED\n');
fprintf('=======================================================\n');
