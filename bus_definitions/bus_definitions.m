%% BUS_DEFINITIONS  Define Simulink.Bus objects for the project
%  Loaded automatically by project_startup.m
%  Compatible with MATLAB R2022b

%% ---- SensorBus ----------------------------------------------------------
%  Carries sensor data through the model
SensorBus = Simulink.Bus;
SensorBus.Description = 'Sensor measurement bus';

elem1 = Simulink.BusElement;
elem1.Name = 'position';
elem1.Dimensions = 1;
elem1.DataType = 'double';
elem1.Unit = 'm';
elem1.Description = 'Measured position';

elem2 = Simulink.BusElement;
elem2.Name = 'velocity';
elem2.Dimensions = 1;
elem2.DataType = 'double';
elem2.Unit = 'm/s';
elem2.Description = 'Measured velocity';

elem3 = Simulink.BusElement;
elem3.Name = 'acceleration';
elem3.Dimensions = 1;
elem3.DataType = 'double';
elem3.Unit = 'm/s^2';
elem3.Description = 'Measured acceleration';

elem4 = Simulink.BusElement;
elem4.Name = 'timestamp';
elem4.Dimensions = 1;
elem4.DataType = 'double';
elem4.Unit = 's';
elem4.Description = 'Sensor timestamp';

SensorBus.Elements = [elem1; elem2; elem3; elem4];

%% ---- ControlBus ---------------------------------------------------------
%  Carries controller outputs
ControlBus = Simulink.Bus;
ControlBus.Description = 'Controller output bus';

ce1 = Simulink.BusElement;
ce1.Name = 'command';
ce1.Dimensions = 1;
ce1.DataType = 'double';
ce1.Unit = 'N';
ce1.Description = 'Force command';

ce2 = Simulink.BusElement;
ce2.Name = 'mode';
ce2.Dimensions = 1;
ce2.DataType = 'uint8';
ce2.Description = 'Control mode (0=off,1=manual,2=auto)';

ce3 = Simulink.BusElement;
ce3.Name = 'error';
ce3.Dimensions = 1;
ce3.DataType = 'double';
ce3.Description = 'Tracking error';

ce4 = Simulink.BusElement;
ce4.Name = 'integrator_state';
ce4.Dimensions = 1;
ce4.DataType = 'double';
ce4.Description = 'Integrator state for anti-windup';

ControlBus.Elements = [ce1; ce2; ce3; ce4];

%% ---- StatusBus ----------------------------------------------------------
%  System health / status information
StatusBus = Simulink.Bus;
StatusBus.Description = 'System status bus';

se1 = Simulink.BusElement;
se1.Name = 'is_active';
se1.Dimensions = 1;
se1.DataType = 'boolean';
se1.Description = 'System active flag';

se2 = Simulink.BusElement;
se2.Name = 'fault_code';
se2.Dimensions = 1;
se2.DataType = 'uint16';
se2.Description = 'Fault code (0 = no fault)';

se3 = Simulink.BusElement;
se3.Name = 'uptime';
se3.Dimensions = 1;
se3.DataType = 'double';
se3.Unit = 's';
se3.Description = 'Time since last reset';

StatusBus.Elements = [se1; se2; se3];

%% ---- Assign to base workspace -------------------------------------------
assignin('base', 'SensorBus',  SensorBus);
assignin('base', 'ControlBus', ControlBus);
assignin('base', 'StatusBus',  StatusBus);

fprintf('  [bus_definitions] Loaded: SensorBus, ControlBus, StatusBus\n');
