%% SETUP_PROJECT  One-time script to create a real MATLAB R2022b Simulink project
%  =========================================================================
%  STEP 1:  In MATLAB, type exactly:
%
%    >> cd('D:\new\SimulinkProject_R2022b')
%    >> run('setup_project.m')
%
%  STEP 2 (after setup):  Re-open anytime with:
%    >> openProject('D:\new\SimulinkProject_R2022b')
%  =========================================================================

%% ---- 0. Identify project root -------------------------------------------
projRoot = pwd;
fprintf('Setting up project in: %s\n', projRoot);

%% ---- 0b. Remove fake .prj file if it exists ----------------------------
fakePrj = fullfile(projRoot, 'project_root.prj');
if isfile(fakePrj)
    delete(fakePrj);
    fprintf('  Removed old project_root.prj placeholder.\n');
end

%% ---- 0c. Remove stale project metadata if present ----------------------
resDir = fullfile(projRoot, 'resources');
if isfolder(resDir)
    rmdir(resDir, 's');
    fprintf('  Cleaned stale resources/ folder.\n');
end
slProjDir = fullfile(projRoot, '.SimulinkProject');
if isfolder(slProjDir)
    rmdir(slProjDir, 's');
    fprintf('  Cleaned stale .SimulinkProject/ folder.\n');
end

%% ---- 0d. Temporarily add folders to path so scripts are reachable ------
addpath(fullfile(projRoot, 'scripts'));1
addpath(fullfile(projRoot, 'docs'));

%% ---- 1. Create the Simulink Project ------------------------------------
%  currentProject / matlab.project.createProject  (R2022b)
fprintf('  Creating Simulink project …\n');
proj = matlab.project.createProject(projRoot);
proj.Name = 'SimulinkProject_R2022b';
proj.Description = 'Complete Simulink project with exact R2022b block names and library paths';

%% ---- 2. Add project folders & put them on the MATLAB path ---------------
folderList = { ...
    'scripts', ...
    'data', ...
    'models', ...
    'libraries', ...
    'utilities', ...
    'bus_definitions', ...
    'signal_definitions', ...
    'callbacks', ...
    'tests', ...
    'docs'};

for k = 1:numel(folderList)
    fPath = fullfile(projRoot, folderList{k});
    if ~isfolder(fPath), mkdir(fPath); end
    try
        addFolderIncludingChildFiles(proj, folderList{k});
    catch
        % folder may already be in the project
    end
    try
        addPath(proj, folderList{k});
    catch
        % already on project path
    end
    fprintf('  ✔ %s\n', folderList{k});
end

%% ---- 3. Add work folder (NOT on path — cache only) ---------------------
workDir = fullfile(projRoot, 'work');
if ~isfolder(workDir), mkdir(workDir); end
try addFolderIncludingChildFiles(proj, 'work'); catch; end

%% ---- 4. Register Startup & Shutdown scripts -----------------------------
startupFile  = fullfile(projRoot, 'scripts', 'project_startup.m');
shutdownFile = fullfile(projRoot, 'scripts', 'project_shutdown.m');

try
    if isfile(startupFile)
        addStartupFile(proj, 'scripts/project_startup.m');
        fprintf('  Startup  → scripts/project_startup.m\n');
    end
    if isfile(shutdownFile)
        addShutdownFile(proj, 'scripts/project_shutdown.m');
        fprintf('  Shutdown → scripts/project_shutdown.m\n');
    end
catch ME
    fprintf('  (Startup/Shutdown hooks skipped: %s)\n', ME.message);
end

%% ---- 5. Set Simulink cache & codegen folders ----------------------------
try
    Simulink.fileGenControl('set', ...
        'CacheFolder',  workDir, ...
        'CodeGenFolder', workDir);
    fprintf('  Cache / codegen → work/\n');
catch
    fprintf('  (Simulink cache config skipped – Simulink not loaded yet)\n');
end

%% ---- 6. Labels (optional, non-fatal) -----------------------------------
try
    addLabel(proj, 'Classification', 'Design');
    addLabel(proj, 'Classification', 'Test');
    addLabel(proj, 'Classification', 'Utility');
catch; end

%% ---- 7. Summary --------------------------------------------------------
fprintf('\n=======================================================\n');
fprintf('  Project "%s" created successfully!\n', proj.Name);
fprintf('  Root: %s\n', projRoot);
fprintf('=======================================================\n');
fprintf('\n  NEXT STEPS:\n');
fprintf('  1) create_main_model       %% build MainModel.slx\n');
fprintf('  2) create_plant_model      %% build PlantModel.slx\n');
fprintf('  3) create_controller_model %% build ControllerModel.slx\n');
fprintf('  4) create_custom_library   %% build CustomLib.slx\n');
fprintf('  5) run_simulation          %% simulate + plot\n');
fprintf('\n  To reopen later:\n');
fprintf('    >> openProject(''%s'')\n', projRoot);
fprintf('\n');
