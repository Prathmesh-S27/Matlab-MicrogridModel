%% GRID_INVERTER_PARAMS  Parameters for GridInverterModel
%  Load before running create_grid_inverter_model.m
%  Compatible with MATLAB R2022b + Simscape Electrical

%% ---- DC Bus ----------------------------------------------------------------
Vdc   = 800;          % DC source voltage              [V]
Cdc   = 2200e-6;      % DC bus capacitance              [F]

%% ---- LC Filter (per phase) -------------------------------------------------
Lf    = 2e-3;         % Filter inductance               [H]
Rf    = 0.1;          % Filter series resistance         [Ohm]

%% ---- Grid ------------------------------------------------------------------
Vgrid = 480;          % Grid line-to-line RMS voltage   [V]
Fgrid = 60;           % Grid frequency                  [Hz]

%% ---- Load (3-phase totals) -------------------------------------------------
Pload = 10e3;         % Active power                    [W]
Qload = 100;          % Inductive reactive power         [var]

%% ---- PWM Inverter Control --------------------------------------------------
Fsw   = 10e3;         % Switching / carrier frequency    [Hz]
ma    = 0.85;         % Modulation index                 [-]

%% ---- Simulation ------------------------------------------------------------
Ts_sim = 5e-6;        % powergui discrete sample time    [s]
Tfinal = 0.2;         % Simulation stop time             [s]

%% ---- Fault Scenario --------------------------------------------------------
fault_on  = 0.10;     % Fault inception time             [s]
fault_off = 0.15;     % Fault clearance time             [s]

%% ---- Fault Detection Thresholds --------------------------------------------
V_thresh = 200;       % Under-voltage threshold (RMS)   [V]
I_thresh = 50;        % Over-current  threshold (RMS)   [A]

fprintf('  [grid_inverter_params] Loaded.\n');
