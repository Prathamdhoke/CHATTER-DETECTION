function [freqs, magnitude, fs, t, F] = process_vibration_data(full_path)
    % This function handles data loading and FFT math
    data = readtable(full_path);
    t  = data{:, 1}; 
    Fx = data{:, 2}; Fy = data{:, 3}; Fz = data{:, 4};
    
    % Resultant Force and Cleaning
    F = sqrt(Fx.^2 + Fy.^2 + Fz.^2);
    F = detrend(F);
    
    dt = mean(diff(t));
    fs = 1/dt;
    
    % FFT Analysis
    N = length(F);
    F_fft = fft(F);
    freqs = (0:floor(N/2)) * (fs/N); 
    magnitude = abs(F_fft(1:length(freqs)));
end