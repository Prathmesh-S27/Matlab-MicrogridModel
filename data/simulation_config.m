%% SIMULATION_CONFIG  Additional simulation / solver configuration
%  Loaded automatically by project_startup.m
%  Compatible with MATLAB R2022b

%% ---- Configuration structure -----------------------------------------------
sim_config.solver       = 'ode4';
sim_config.fixed_step   = Ts;            % inherits from model_parameters
sim_config.stop_time    = Tfinal;        % inherits from model_parameters
sim_config.max_step     = Ts;
sim_config.save_format  = 'Timeseries';

%% ---- Logging options -------------------------------------------------------
sim_config.signal_logging    = true;
sim_config.state_logging     = true;
sim_config.output_logging    = true;
sim_config.log_variable_name = 'logsout';

%% ---- Code generation (optional) -------------------------------------------
sim_config.target       = 'grt.tlc';    % Generic Real-Time target
sim_config.language     = 'C';
sim_config.generate_report = true;

%% ---- Input time series for "From Workspace" block -------------------------
t_vec = (0:Ts:Tfinal)';
u_vec = sin(2*pi*1*t_vec);              % 1-Hz sine reference
input_timeseries = timeseries(u_vec, t_vec);
input_timeseries.Name = 'Reference';

fprintf('  [simulation_config] Loaded.\n');
