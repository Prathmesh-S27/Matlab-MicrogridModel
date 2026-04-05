# Microgrid Dynamic Operation Modes — Simulink Project

MATLAB R2022b / Simulink 10.6 project for **modeling and simulation of microgrid dynamic operation modes** including grid-connected, islanded, fault, load-step, and reconnection scenarios.

---

## Features

- **Solar PV** (800 V DC) + IGBT inverter + RL filter
- **Battery ESS** (900 V DC) + IGBT inverter + RL filter
- **Diesel Generator** (480 V, 5 MVA)
- **Grid** (480 V, 100 MVA) + Main Circuit Breaker
- **Static Load** (10 kW) + **Switchable Load** (5 kW)
- **Three-Phase Fault** (ABC-to-ground)
- **Islanding Detection** (undervoltage + overcurrent with startup blanking)
- **5 Dynamic Operation Modes** in a single simulation

---

## Requirements

- **MATLAB R2022b** (9.13)
- **Simulink 10.6**
- **Simscape Electrical** / Specialized Power Systems (`powerlib`)

---

## Setup & Run

```matlab
% 1. Open MATLAB, navigate to the project folder
cd('D:\new\SimulinkProject_R2022b')

% 2. Add paths
addpath('scripts', 'data', 'models', 'bus_definitions', 'signal_definitions', ...
        'callbacks', 'utilities', 'tests')

% 3. Open the Microgrid model
open_system('models/MicrogridModel.slx')

% 4. Run simulation
sim('MicrogridModel');

% 5. View results (scopes inside the model)
open_system('MicrogridModel/Scope_V')    % PCC voltages
open_system('MicrogridModel/Scope_I')    % PCC currents
open_system('MicrogridModel/Scope_Fault') % Protection flag
```

### Optional — Grid Inverter Model

```matlab
open_system('models/GridInverterModel.slx')
sim('GridInverterModel');
```

---

## Simulation Event Timeline

| Time (s) | Event | Mode |
|-----------|-------|------|
| 0.00 – 0.10 | Steady state | Grid-Connected |
| 0.10 – 0.15 | Three-phase fault | Fault |
| 0.15 | CB_Main opens | Transition → Islanded |
| 0.15 – 0.25 | PV + BESS + DG supply load | Islanded |
| 0.25 | +5 kW load connects | Load Step |
| 0.35 | CB_Main recloses | Reconnection |
| 0.35 – 0.50 | Restored operation | Grid-Connected |

---

## Project Structure

```
SimulinkProject_R2022b/
├── models/                  ← Simulink models (.slx)
│   ├── MicrogridModel.slx       (main model — 5 operation modes)
│   ├── GridInverterModel.slx    (standalone grid inverter)
│   ├── MainModel.slx
│   ├── PlantModel.slx
│   └── ControllerModel.slx
├── scripts/                 ← Build & run scripts
├── data/                    ← Parameter files
├── bus_definitions/         ← Simulink bus definitions
├── signal_definitions/      ← Signal definitions
├── callbacks/               ← Model callbacks
├── utilities/               ← Helper utilities
├── tests/                   ← Test scripts
├── resources/               ← Simulink project metadata
└── setup_project.m          ← One-time project setup
```

---

## Upload to GitHub

```bash
# 1. Initialize git (run once)
cd D:\new\SimulinkProject_R2022b
git init
git branch -M main

# 2. Create a .gitignore (recommended)
#    Add: work/, *.slxc, slprj/, *.autosave

# 3. Stage and commit
git add .
git commit -m "Initial commit: Microgrid Simulink Project"

# 4. Push to GitHub (create a repo on github.com first)
git remote add origin https://github.com/Prathmesh-S27/Matlab-MicrogridModel.git
git push -u origin main
```

---

## License

Academic / Educational use.
