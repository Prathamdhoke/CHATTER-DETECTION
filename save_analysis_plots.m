function save_analysis_plots(t, F, freqs, magnitude, fs, file_name, output_folder)
    % This function handles the plotting and saving
    fig = figure('Visible', 'off'); 
    set(fig, 'Position', [100, 100, 800, 900]);

    % Subplot 1: Time Domain
    subplot(3,1,1);
    plot(t, F, 'Color', [0 0.447 0.741]); 
    title(['Time Domain: ', file_name]);
    xlabel('Time (s)'); ylabel('Force Magnitude'); grid on;

    % Subplot 2: Frequency Domain
    subplot(3,1,2);
    plot(freqs, magnitude, 'r', 'LineWidth', 1.2); 
    title('Frequency Spectrum (FFT)');
    xlabel('Frequency (Hz)'); ylabel('Amplitude'); 
    xlim([0 fs/2]); grid on;

    % Subplot 3: Spectrogram
    subplot(3,1,3);
    [~, f_spec, t_spec, p] = spectrogram(F, 256, 250, 256, fs, 'yaxis');
    surf(t_spec, f_spec, 10*log10(p), 'EdgeColor', 'none');
    view(0, 90); axis tight; colormap jet; colorbar;
    title('Spectrogram (Time-Frequency)');
    xlabel('Time (s)'); ylabel('Freq (Hz)');

    save_name = strrep(file_name, '.csv', '_summary.png');
    saveas(fig, fullfile(output_folder, save_name));
    close(fig); 
end