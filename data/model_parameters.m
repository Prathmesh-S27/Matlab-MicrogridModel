%% MODEL_PARAMETERS  Base-workspace parameters for all models
%  Loaded automatically by project_startup.m
%  Compatible with MATLAB R2022b

%% ---- Simulation Timing ---------------------------------------------------
Ts     = 0.001;       % Fixed-step sample time [s]
Tfinal = 10;          % Simulation stop time   [s]

%% ---- Plant Parameters (2nd-order system) ---------------------------------
%  G(s) = num / den = wn^2 / (s^2 + 2*zeta*wn*s + wn^2)
plant_params.wn   = 10;             % Natural frequency  [rad/s]
plant_params.zeta = 0.7;            % Damping ratio      [-]

plant_params.num = [plant_params.wn^2];
plant_params.den = [1,  2*plant_params.zeta*plant_params.wn,  plant_params.wn^2];

%  State-space representation  (controllable canonical form)
plant_params.A = [0, 1; -plant_params.wn^2, -2*plant_params.zeta*plant_params.wn];
plant_params.B = [0; plant_params.wn^2];
plant_params.C = [1, 0];
plant_params.D = 0;

%% ---- Controller Parameters -----------------------------------------------
ctrl_params.Kp = 2.0;         % Proportional gain
ctrl_params.Ki = 5.0;         % Integral gain
ctrl_params.Kd = 0.1;         % Derivative gain
ctrl_params.N  = 100;         % Filter coefficient for derivative

%% ---- Actuator Limits ------------------------------------------------------
actuator.upper_limit =  10;
actuator.lower_limit = -10;
actuator.rate_limit  =   5;   % [units/s]

%% ---- Sensor Parameters ----------------------------------------------------
sensor.noise_power    = 0.001;
sensor.sample_time    = Ts;
sensor.quantization   = 0.01;

fprintf('  [model_parameters] Loaded.  Ts=%.4f s, Tfinal=%.1f s\n', Ts, Tfinal);
