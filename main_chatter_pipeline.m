%% ME623: MAIN CHATTER DETECTION PIPELINE (DUAL-FLAG SYSTEM)
clc; clear; close all;

% 1. SETUP
folder_path = 'Dataset';
output_folder = 'Plots';
if ~exist(output_folder, 'dir'), mkdir(output_folder); end

files = dir(fullfile(folder_path, '*.csv'));
fprintf('Total files found: %d\n\n', length(files));
results = [];

% 2. EXECUTION LOOP
for i = 1:length(files)
    file_name = files(i).name;
    full_path = fullfile(folder_path, file_name);
    
    % --- Phase 1: Parameter Extraction ---
    tokens = regexp(file_name, '(\d+)mm(\d+)', 'tokens');
    if isempty(tokens), continue; end
    
    fprintf('Processing %d/%d: %s\n', i, length(files), file_name);
    
    DOC = str2double(tokens{1}{1});
    SPEED = str2double(tokens{1}{2});
    
    % --- Phase 2: Signal Processing (Modular Call) ---
    [freqs, magnitude, fs, t, F] = process_vibration_data(full_path);
    
    % --- Phase 3: Feature Extraction (Dual-Method) ---
    rms_val = rms(F);
    energy_ratio = sum(magnitude(freqs > 0.3*max(freqs))) / sum(magnitude);
    peak_ratio = max(magnitude) / mean(magnitude);
    
    % Spectrogram Max Power
    [~, ~, ~, p] = spectrogram(F, 256, 250, 256, fs);
    spec_power_max = max(10*log10(p(:))); 
    
    % --- Phase 4: Decision Logic (Dual-Flags) ---
    % Flag 1: FFT Logic
    if (energy_ratio > 0.50) && (peak_ratio > 35)
        chatter_fft = 1;
    else
        chatter_fft = 0;
    end
    
    % Flag 2: Spectrogram Logic
    if spec_power_max > -25 
        chatter_spec = 1;
    else
        chatter_spec = 0;
    end
    
    % --- Phase 5: Visualization (Modular Call) ---
    save_analysis_plots(t, F, freqs, magnitude, fs, file_name, output_folder);
    
    % IMPORTANT: We are saving exactly 7 items here
    % [1:DOC, 2:SPEED, 3:RMS, 4:Ratio, 5:Peak, 6:FFT_Flag, 7:Spec_Flag]
    current_result = [DOC, SPEED, rms_val, energy_ratio, peak_ratio, chatter_fft, chatter_spec];
    results = [results; current_result];
end

% 3. FINAL OUTPUTS
if isempty(results)
    error('No files were processed. Check your Dataset folder and filenames!');
else
    % We define exactly 7 names for our 7 columns
    col_names = {'DOC_mm', 'Speed_RPM', 'RMS', 'EnergyRatio', 'PeakRatio', 'Chatter_FFT', 'Chatter_Spec'};
    
    results_table = array2table(results, 'VariableNames', col_names);

    fprintf('\nFinal Analysis Results:\n');
    disp(results_table);
    writetable(results_table, 'chatter_results.csv');
    fprintf('\nDone! Check "chatter_results.csv" for the dual-flag comparison.\n');
end