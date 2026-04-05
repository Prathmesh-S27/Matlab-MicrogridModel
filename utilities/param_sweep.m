%% PARAM_SWEEP  Parameter sweep utility for design exploration
%  Compatible with MATLAB R2022b
%
%  Usage:  param_sweep()   (after project_startup)

function param_sweep()
    %% ---- Configuration -------------------------------------------------
    Kp_range = linspace(0.5, 5.0, 10);
    
    % Load parameters
    projectDir = fileparts(fileparts(mfilename('fullpath')));
    run(fullfile(projectDir, 'data', 'model_parameters.m'));
    run(fullfile(projectDir, 'data', 'simulation_config.m'));
    
    % Ensure model
    if ~isfile(fullfile(projectDir, 'models', 'MainModel.slx'))
        run(fullfile(projectDir, 'scripts', 'create_main_model.m'));
    end
    
    %% ---- Sweep ---------------------------------------------------------
    results = struct('Kp', {}, 'overshoot', {}, 'settling_time', {});
    
    figure('Name','Parameter Sweep','NumberTitle','off');
    hold on;
    
    for idx = 1:numel(Kp_range)
        ctrl_params.Kp = Kp_range(idx);
        assignin('base', 'ctrl_params', ctrl_params);
        
        simOut = sim('MainModel', ...
            'StopTime', num2str(Tfinal), ...
            'Solver',   'ode4', ...
            'FixedStep', num2str(Ts));
        
        t = simOut.tout;
        y = simOut.yout;
        
        % Metrics
        yss = y(end);
        overshoot_pct = (max(y) - yss) / yss * 100;
        idx_settled = find(abs(y - yss) < 0.02*abs(yss), 1, 'first');
        if ~isempty(idx_settled)
            settling = t(idx_settled);
        else
            settling = Tfinal;
        end
        
        results(idx).Kp = Kp_range(idx);
        results(idx).overshoot = overshoot_pct;
        results(idx).settling_time = settling;
        
        plot(t, y, 'DisplayName', sprintf('Kp=%.2f', Kp_range(idx)));
    end
    
    xlabel('Time [s]'); ylabel('Output');
    title('Kp Sweep – Step Response');
    legend('Location','best');
    grid on;
    
    %% ---- Print summary table -------------------------------------------
    fprintf('\n%-8s  %-12s  %-15s\n', 'Kp', 'Overshoot%', 'Settling [s]');
    fprintf('%-8s  %-12s  %-15s\n', '------', '----------', '------------');
    for k = 1:numel(results)
        fprintf('%-8.2f  %-12.2f  %-15.4f\n', ...
            results(k).Kp, results(k).overshoot, results(k).settling_time);
    end
end
