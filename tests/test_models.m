%% TEST_MODELS  Verification test suite for all Simulink models
%  Compatible with MATLAB R2022b
%
%  Run from project root:  runtests('tests')

%% ---- Setup -----------------------------------------------------------------
function tests = test_models
    tests = functiontests(localfunctions);
end

%% ---- Test: Parameters load without error -----------------------------------
function testParametersLoad(testCase)
    run(fullfile(projectRoot(), 'data', 'model_parameters.m'));
    verifyEqual(testCase, exist('Ts','var'), 1);
    verifyEqual(testCase, exist('plant_params','var'), 1);
    verifyEqual(testCase, exist('ctrl_params','var'), 1);
end

%% ---- Test: Bus definitions load without error ------------------------------
function testBusDefinitionsLoad(testCase)
    run(fullfile(projectRoot(), 'bus_definitions', 'bus_definitions.m'));
    verifyClass(testCase, evalin('base','SensorBus'),  'Simulink.Bus');
    verifyClass(testCase, evalin('base','ControlBus'), 'Simulink.Bus');
    verifyClass(testCase, evalin('base','StatusBus'),  'Simulink.Bus');
end

%% ---- Test: Signal definitions load without error ---------------------------
function testSignalDefinitionsLoad(testCase)
    run(fullfile(projectRoot(), 'signal_definitions', 'signal_definitions.m'));
    verifyClass(testCase, evalin('base','sig_reference'), 'Simulink.Signal');
end

%% ---- Test: MainModel builds without error ----------------------------------
function testMainModelBuilds(testCase)
    run(fullfile(projectRoot(), 'data', 'model_parameters.m'));
    run(fullfile(projectRoot(), 'data', 'simulation_config.m'));
    
    mdl = 'MainModel';
    if ~isfile(fullfile(projectRoot(), 'models', [mdl '.slx']))
        run(fullfile(projectRoot(), 'scripts', 'create_main_model.m'));
    end
    load_system(fullfile(projectRoot(), 'models', mdl));
    verifyTrue(testCase, bdIsLoaded(mdl));
    close_system(mdl, 0);
end

%% ---- Test: PlantModel builds without error ---------------------------------
function testPlantModelBuilds(testCase)
    run(fullfile(projectRoot(), 'data', 'model_parameters.m'));
    
    mdl = 'PlantModel';
    if ~isfile(fullfile(projectRoot(), 'models', [mdl '.slx']))
        run(fullfile(projectRoot(), 'scripts', 'create_plant_model.m'));
    end
    load_system(fullfile(projectRoot(), 'models', mdl));
    verifyTrue(testCase, bdIsLoaded(mdl));
    close_system(mdl, 0);
end

%% ---- Test: ControllerModel builds without error ----------------------------
function testControllerModelBuilds(testCase)
    run(fullfile(projectRoot(), 'data', 'model_parameters.m'));
    
    mdl = 'ControllerModel';
    if ~isfile(fullfile(projectRoot(), 'models', [mdl '.slx']))
        run(fullfile(projectRoot(), 'scripts', 'create_controller_model.m'));
    end
    load_system(fullfile(projectRoot(), 'models', mdl));
    verifyTrue(testCase, bdIsLoaded(mdl));
    close_system(mdl, 0);
end

%% ---- Test: Plant transfer function is stable --------------------------------
function testPlantStability(testCase)
    run(fullfile(projectRoot(), 'data', 'model_parameters.m'));
    poles = roots(plant_params.den);
    verifyTrue(testCase, all(real(poles) < 0), ...
        'All plant poles must be in the left-half plane.');
end

%% ---- Helper: project root path ---------------------------------------------
function p = projectRoot()
    p = fileparts(fileparts(mfilename('fullpath')));   % up from /tests
end
