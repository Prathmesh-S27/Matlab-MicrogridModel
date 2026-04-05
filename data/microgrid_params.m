%% MICROGRID_PARAMS
%  Parameter definitions for the Microgrid Dynamic Operation Modes model.
%  Loaded by: create_microgrid_model.m
%  =========================================================================

%% --- PV System ---
Vdc_pv   = 800;          % PV array DC bus voltage             [V]
Cdc_pv   = 1000e-6;      % DC bus filter capacitance           [F]
Rdc_pv   = 0.01;         % DC cap ESR (breaks V||C constraint) [Ohm]
Lf_pv    = 5e-3;         % Output filter inductance per phase  [H]
Rf_pv    = 0.5;          % Output filter resistance per phase  [Ohm]
ma_pv    = 0.98;         % SPWM modulation index (matched to 480V grid) [-]

%% --- Battery Energy Storage System (BESS) ---
Vdc_bess = 900;          % Battery DC bus voltage              [V]
Cdc_bess = 2200e-6;      % DC bus filter capacitance           [F]
Rdc_bess = 0.01;         % DC cap ESR                          [Ohm]
Lf_bess  = 5e-3;         % Output filter inductance per phase  [H]
Rf_bess  = 0.5;          % Output filter resistance per phase  [Ohm]
ma_bess  = 0.871;        % SPWM modulation index (matched to 480V grid) [-]

%% --- Diesel Generator ---
Vdg      = 480;          % Terminal voltage (L-L RMS)          [V]
Fdg      = 60;           % Frequency                           [Hz]
Scc_dg   = 5e6;          % Short-circuit level (soft source)   [VA]

%% --- Grid ---
Vgrid    = 480;          % Line-to-line RMS voltage            [V]
Fgrid    = 60;           % Frequency                           [Hz]
Scc_grid = 100e6;        % Short-circuit level (stiff grid)    [VA]

%% --- Loads ---
Pload_s  = 10e3;         % Static load active power            [W]
Qload_s  = 100;          % Static load reactive power          [var]
Pload_d  = 5e3;          % Dynamic load active power           [W]
Qload_d  = 50;           % Dynamic load reactive power         [var]

%% --- PWM ---
fsw      = 10e3;         % Switching frequency                 [Hz]

%% --- Simulation ---
Ts_sim   = 5e-6;         % Discrete powergui sample time       [s]
Tfinal   = 0.5;          % Total simulation time               [s]

%% --- Event Timeline ---
t_fault  = [0.10 0.13];  % Three-phase fault on / off (30 ms)  [s]
t_cbm    = [0.15 0.35];  % CB_Main open / reclose (island/reconnect) [s]
t_cbdg   = [0.15];       % CB_DG close (DG starts at islanding) [s]
t_cbl    = [0.25];       % CB_Load close (load step)           [s]

%% --- Protection Thresholds ---
V_thresh = 200;           % Undervoltage magnitude threshold    [V]
I_thresh = 800;           % Overcurrent magnitude threshold     [A]
