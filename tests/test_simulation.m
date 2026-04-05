%% TEST_SIMULATION  End-to-end simulation test
%  Compatible with MATLAB R2022b

function tests = test_simulation
    tests = functiontests(localfunctions);
end

%% ---- Test: Simulation runs to completion -----------------------------------
function testSimulationRuns(testCase)
    projectDir = fileparts(fileparts(mfilename('fullpath')));
    
    % Load params
    run(fullfile(projectDir, 'data', 'model_parameters.m'));
    run(fullfile(projectDir, 'data', 'simulation_config.m'));
    
    % Ensure model exists
    if ~isfile(fullfile(projectDir, 'models', 'MainModel.slx'))
        run(fullfile(projectDir, 'scripts', 'create_main_model.m'));
    end
    
    % Simulate
    simOut = sim('MainModel', ...
        'StopTime', num2str(Tfinal), ...
        'Solver',   'ode4', ...
        'FixedStep', num2str(Ts));
    
    % Verify output exists and simulation reached stop time
    verifyNotEmpty(testCase, simOut.tout);
    verifyEqual(testCase, simOut.tout(end), Tfinal, 'AbsTol', Ts);
end

%% ---- Test: Output is bounded -----------------------------------------------
function testOutputBounded(testCase)
    projectDir = fileparts(fileparts(mfilename('fullpath')));
    run(fullfile(projectDir, 'data', 'model_parameters.m'));
    run(fullfile(projectDir, 'data', 'simulation_config.m'));
    
    if ~isfile(fullfile(projectDir, 'models', 'MainModel.slx'))
        run(fullfile(projectDir, 'scripts', 'create_main_model.m'));
    end
    
    simOut = sim('MainModel', ...
        'StopTime', num2str(Tfinal), ...
        'Solver',   'ode4', ...
        'FixedStep', num2str(Ts));
    
    y = simOut.yout;
    verifyTrue(testCase, all(abs(y) < 100), ...
        'Output should remain bounded (< 100).');
end
