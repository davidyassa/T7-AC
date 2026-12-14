function fig = modulation_plot(samples, sampleRate, caption, frequencyLimits, timeSpan)
%MODULATION_PLOT Plot a time excerpt and the complete record's spectrum.

    count = numel(samples);
    timeCount = min(count, max(1, round(timeSpan * sampleRate)));
    k = (1:timeCount)';
    frequency = (-floor(count/2):ceil(count/2)-1)' * (sampleRate / count);
    inView = frequency >= frequencyLimits(1) & frequency <= frequencyLimits(2);
    spectrum = abs(fftshift(fft(samples))) / count;

    ink = [0.12, 0.18, 0.23];
    trace = [0.04, 0.35, 0.55];
    fig = figure('Name', caption, 'NumberTitle', 'off', 'Color', 'white', ...
        'Position', [80, 80, 860, 560]);
    tiles = tiledlayout(fig, 2, 1, 'TileSpacing', 'compact', 'Padding', 'compact');
    title(tiles, caption, 'Color', ink, 'FontSize', 15);
    timeAxes = nexttile(tiles);
    plot(timeAxes, (k-1)/sampleRate, samples(k), 'Color', trace); grid on;
    xlabel('Time (s)'); ylabel('Amplitude');
    spectralAxes = nexttile(tiles);
    plot(spectralAxes, frequency(inView)/1000, 20*log10(max(spectrum(inView), 1e-8)), ...
        'Color', trace); grid on;
    xlim(frequencyLimits/1000);
    xlabel('Frequency (kHz)'); ylabel('Magnitude (dBFS)');
    set([timeAxes, spectralAxes], 'Color', 'white', 'XColor', ink, 'YColor', ink, ...
        'GridColor', [0.42, 0.5, 0.55], 'FontSize', 11);
end
