%% PLOT_RESULTS  Post-simulation plotting
%  Called from run_simulation.m after sim() completes
%  Compatible with MATLAB R2022b

%% ---- Extract logged data ---------------------------------------------------
if exist('simOut','var')
    t = simOut.tout;
    y = simOut.yout;  % depends on model logging config
else
    warning('No simOut found in workspace. Run run_simulation.m first.');
    return;
end

%% ---- Figure 1: Time Response -----------------------------------------------
figure('Name','Time Response','NumberTitle','off','Position',[100 300 800 500]);

subplot(2,1,1);
plot(t, y, 'b', 'LineWidth', 1.5); hold on;
% Plot reference if available
if exist('input_timeseries','var')
    plot(input_timeseries.Time, input_timeseries.Data, 'r--', 'LineWidth', 1);
end
xlabel('Time [s]');
ylabel('Output');
title('Plant Output vs Reference');
legend('Output','Reference','Location','best');
grid on;

subplot(2,1,2);
if exist('input_timeseries','var')
    ref_resampled = interp1(input_timeseries.Time, input_timeseries.Data, t, 'linear', 0);
    plot(t, ref_resampled - y, 'm', 'LineWidth', 1);
    xlabel('Time [s]');
    ylabel('Error');
    title('Tracking Error');
    grid on;
end

%% ---- Figure 2: Phase Portrait (if state data available) -------------------
figure('Name','Analysis','NumberTitle','off','Position',[150 200 800 400]);

subplot(1,2,1);
if length(y) > 1
    dy = gradient(y, mean(diff(t)));
    plot(y, dy, 'b', 'LineWidth', 1);
    xlabel('Position'); ylabel('Velocity');
    title('Phase Portrait');
    grid on;
end

subplot(1,2,2);
if ~isempty(t)
    Fs = 1/mean(diff(t));
    N = length(y);
    f = (0:N-1)*(Fs/N);
    Y_fft = abs(fft(y))/N;
    plot(f(1:floor(N/2)), Y_fft(1:floor(N/2)), 'k', 'LineWidth', 1);
    xlabel('Frequency [Hz]');
    ylabel('|Y(f)|');
    title('Frequency Spectrum');
    grid on;
    xlim([0 50]);
end

fprintf('Plots generated.\n');
