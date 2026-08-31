%% INDIVIDUAL FILE CHATTER ANALYZER (HYBRID + TIME-INTERVAL DETECTION)
clc; clear; close all;

% 1. SELECT FILE
folder_path = 'Dataset';
files = dir(fullfile(folder_path, '*.csv'));

if isempty(files)
    error('No files found in Dataset folder!');
end

% Display list for the user
fprintf('Available Files:\n');
for k = 1:length(files)
    fprintf('[%d] %s\n', k, files(k).name);
end

file_idx = input('\nEnter the file number to analyze: ');

if file_idx < 1 || file_idx > length(files)
    error('Invalid file selection.');
end

selected_file = files(file_idx).name;
full_path = fullfile(folder_path, selected_file);

% 2. LOAD & PROCESS DATA
fprintf('\nAnalyzing: %s...\n', selected_file);
[freqs, magnitude, fs, t, F] = process_vibration_data(full_path);

%% ===== GLOBAL ANALYSIS (FFT + SPECTROGRAM) =====

% --- FFT-Based Global Features ---
energy_ratio_global = sum(magnitude(freqs > 0.3*max(freqs))) / sum(magnitude);
peak_ratio_global = max(magnitude) / mean(magnitude);

if (energy_ratio_global > 0.50) && (peak_ratio_global > 35)
    chatter_fft_flag = 1;
else
    chatter_fft_flag = 0;
end

% --- Spectrogram-Based Global Feature ---
[~, ~, ~, p] = spectrogram(F, 256, 250, 256, fs);
spec_power_max = max(10*log10(p(:)));

if spec_power_max > -25
    chatter_spec_flag = 1;
else
    chatter_spec_flag = 0;
end

%% ===== SLIDING WINDOW ANALYSIS =====
window_size = floor(0.5 * fs); % 0.5 sec
step_size = floor(0.1 * fs);   % 0.1 sec

chatter_intervals = [];
is_chatter_active = false;
start_time = 0;

fprintf('Scanning for chatter intervals...\n');

for start_idx = 1 : step_size : (length(F) - window_size)
    
    end_idx = start_idx + window_size;
    chunk = F(start_idx:end_idx);
    chunk_t = t(start_idx);
    
    % FFT on chunk
    chunk_fft = abs(fft(detrend(chunk)));
    chunk_freqs = (0:length(chunk_fft)-1)*(fs/length(chunk_fft));
    half = 1:floor(length(chunk_fft)/2);
    
    chunk_mag = chunk_fft(half);
    chunk_f = chunk_freqs(half);
    
    % Features
    e_ratio = sum(chunk_mag(chunk_f > 0.3*max(chunk_f))) / sum(chunk_mag);
    p_ratio = max(chunk_mag) / mean(chunk_mag);
    
    % Decision
    if (e_ratio > 0.45) && (p_ratio > 25)
        if ~is_chatter_active
            start_time = chunk_t;
            is_chatter_active = true;
        end
    else
        if is_chatter_active
            chatter_intervals = [chatter_intervals; start_time, chunk_t];
            is_chatter_active = false;
        end
    end
end

% Catch last interval
if is_chatter_active
    chatter_intervals = [chatter_intervals; start_time, t(end)];
end

%% ===== FINAL RESULTS =====

fprintf('\n======================================\n');
fprintf('REPORT FOR: %s\n', selected_file);
fprintf('======================================\n');

fprintf('\n========== FINAL DECISION ==========\n');

% FFT Result
if chatter_fft_flag
    fprintf('FFT Analysis: ⚠️ CHATTER DETECTED\n');
else
    fprintf('FFT Analysis: ✅ STABLE\n');
end

% Spectrogram Result
if chatter_spec_flag
    fprintf('Spectrogram Analysis: ⚠️ CHATTER DETECTED\n');
else
    fprintf('Spectrogram Analysis: ✅ STABLE\n');
end

% Sliding Window Result
if isempty(chatter_intervals)
    fprintf('Sliding Window: ✅ NO LOCAL CHATTER\n');
else
    fprintf('Sliding Window: ⚠️ CHATTER INTERVALS DETECTED\n');
    for row = 1:size(chatter_intervals, 1)
        fprintf('Interval %d: %.2f sec to %.2f sec\n', ...
            row, chatter_intervals(row,1), chatter_intervals(row,2));
    end
end

% Final Hybrid Decision
if chatter_fft_flag || chatter_spec_flag
    fprintf('\nFINAL RESULT: ⚠️ CHATTER PRESENT (HYBRID DETECTION)\n');
else
    fprintf('\nFINAL RESULT: ✅ STABLE CUTTING\n');
end

%% ===== VISUALIZATION =====

figure('Name', 'Complete Analysis');

% --- 1. TIME SIGNAL ---
subplot(3,1,1);
plot(t, F); hold on;
if ~isempty(chatter_intervals)
    for row = 1:size(chatter_intervals,1)
        x_fill = [chatter_intervals(row,1), chatter_intervals(row,2), ...
                  chatter_intervals(row,2), chatter_intervals(row,1)];
        y_limits = ylim;
        y_fill = [y_limits(1), y_limits(1), y_limits(2), y_limits(2)];
        fill(x_fill, y_fill, 'r', 'FaceAlpha', 0.2, 'EdgeColor', 'none');
    end
end
title(['Chatter Intervals in ', selected_file]);
xlabel('Time (s)'); ylabel('Force'); grid on;

% --- 2. FFT ---
subplot(3,1,2);
plot(freqs, magnitude);
title('FFT Spectrum');
xlabel('Frequency (Hz)');
ylabel('Magnitude');
grid on;

% --- 3. SPECTROGRAM ---
subplot(3,1,3);
spectrogram(F, 256, 200, 512, fs, 'yaxis');
colormap jet;
colorbar;
title('Spectrogram (Time-Frequency)');