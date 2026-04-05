%% RUN_SIMULATION  Master script to build models and run the simulation
%  Compatible with MATLAB R2022b
%
%  Workflow:
%    1. Load parameters (already done by project_startup)
%    2. Programmatically create .slx models (if they don't exist)
%    3. Simulate MainModel
%    4. Plot results

%% ---- 1. Ensure parameters are loaded -------------------------------------
if ~exist('Ts','var')
    run(fullfile(fileparts(mfilename('fullpath')), 'project_startup.m'));
end

%% ---- 2. Build models if .slx files don't exist --------------------------
modelsDir = fullfile(fileparts(mfilename('fullpath')), '..', 'models');

if ~isfile(fullfile(modelsDir, 'PlantModel.slx'))
    fprintf('Creating PlantModel.slx …\n');
    run(fullfile(fileparts(mfilename('fullpath')), 'create_plant_model.m'));
end

if ~isfile(fullfile(modelsDir, 'ControllerModel.slx'))
    fprintf('Creating ControllerModel.slx …\n');
    run(fullfile(fileparts(mfilename('fullpath')), 'create_controller_model.m'));
end

if ~isfile(fullfile(modelsDir, 'MainModel.slx'))
    fprintf('Creating MainModel.slx …\n');
    run(fullfile(fileparts(mfilename('fullpath')), 'create_main_model.m'));
end

%% ---- 3. Simulate ----------------------------------------------------------
fprintf('Running simulation …\n');
simOut = sim('MainModel', ...
    'StopTime',         num2str(Tfinal), ...
    'Solver',           'ode4', ...
    'FixedStep',        num2str(Ts), ...
    'SaveTime',         'on', ...
    'SaveOutput',       'on', ...
    'ReturnWorkspaceOutputs', 'on');

fprintf('Simulation complete. Elapsed: %.2f s\n', simOut.SimulationMetadata.TimingInfo.TotalElapsedWallTime);

%% ---- 4. Plot results -------------------------------------------------------
run(fullfile(fileparts(mfilename('fullpath')), 'plot_results.m'));
