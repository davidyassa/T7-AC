function results = david_dsb_coherent(audioPath, options)
%DAVID_DSB_COHERENT Run Experiment 1, steps 8–10, on the assignment audio.
% Call with no arguments or pass the path to a 48 kHz audio file.
% Use PlayAudio=false for unattended runs and OutputDirectory to save PNGs.
% Signal Processing Toolbox is used for resampling.

    arguments
        audioPath (1,1) string = ""
        options.PlayAudio (1,1) logical = true
        options.OutputDirectory (1,1) string = ""
    end

    if strlength(audioPath) == 0
        [message, settings] = assignment_setup();
    else
        [message, settings] = assignment_setup(audioPath);
    end

    audioRate = settings.audioSampleRate;
    simulationRate = settings.simulationSampleRate;
    cutoff = settings.basebandCutoffHz;
    carrier = settings.carrierHz;
    [up, down] = rat(simulationRate / audioRate);

    % Generate DSB-SC locally by multiplying the filtered message by the carrier.
    reference = ideal_lowpass(message, audioRate, cutoff);
    baseband = resample(reference, up, down);
    time = (0:numel(baseband)-1)' / simulationRate;
    transmitted = baseband .* cos(2*pi*carrier*time);

    % Set the SNR at the receiver input using the measured RF signal power.
    % Reuse the noise realization so oscillator changes are compared fairly.
    inputSNRdB = [Inf; 0; 10; 30];
    noiseStream = RandStream('mt19937ar', 'Seed', 137);
    unitNoise = randn(noiseStream, size(transmitted));
    unitNoise = unitNoise / sqrt(mean(unitNoise.^2));
    signalPower = mean(transmitted.^2);
    noiseGain = sqrt(signalPower * 10.^(-inputSNRdB / 10));
    measuredSNRdB = 10*log10(signalPower ./ (noiseGain.^2 * mean(unitNoise.^2)));

    frequencyOffsetHz = [0; 100; 0];
    phaseErrorDeg = [0; 0; 20];
    receiverHz = carrier + frequencyOffsetHz;
    recovered = zeros(numel(reference), numel(inputSNRdB), numel(receiverHz));

    for receiver = 1:numel(receiverHz)
        oscillator = 2*cos(2*pi*receiverHz(receiver)*time + deg2rad(phaseErrorDeg(receiver)));

        % The mixer, low-pass filter and resampler are linear. Demodulate the
        % clean signal and unit noise once, then combine them at each SNR.
        clean = recover_audio(transmitted .* oscillator, simulationRate, cutoff, up, down, numel(reference));
        noise = recover_audio(unitNoise .* oscillator, simulationRate, cutoff, up, down, numel(reference));
        recovered(:, :, receiver) = clean + noise * noiseGain.';
    end

    % Errors use the same filtered reference and amplitude scale for every case.
    referenceRms = sqrt(mean(reference.^2));
    errorRms = reshape(sqrt(mean((recovered - reference).^2, 1)), [], 1);
    metrics = table(repelem((8:10)', numel(inputSNRdB)), ...
        repelem(receiverHz, numel(inputSNRdB)), ...
        repelem(frequencyOffsetHz, numel(inputSNRdB)), ...
        repelem(phaseErrorDeg, numel(inputSNRdB)), ...
        repmat(inputSNRdB, numel(receiverHz), 1), ...
        repmat(measuredSNRdB, numel(receiverHz), 1), ...
        100 * errorRms / referenceRms, 20*log10(referenceRms ./ errorRms), ...
        'VariableNames', {'Step', 'ReceiverHz', 'OffsetHz', 'PhaseDeg', ...
        'TargetSNRdB', 'MeasuredSNRdB', 'RelativeRMSEPercent', 'ReferenceSNRdB'});

    synchronized = recovered(:, 1, 1);
    phaseShifted = recovered(:, 1, 3);
    results = struct('settings', settings, 'reference', reference, ...
        'recovered', recovered, 'metrics', metrics, ...
        'phaseGain', dot(synchronized, phaseShifted) / dot(synchronized, synchronized));

    fprintf('Step 9: Receiver offset = %+g Hz. The signed beat period is %.1f ms.\n', ...
        frequencyOffsetHz(2), 1000 / frequencyOffsetHz(2));
    fprintf('Step 10: Noiseless phase gain = %.5f (predicted cos(20 degrees) = %.5f).\n', ...
        results.phaseGain, cosd(phaseErrorDeg(3)));
    disp(metrics);

    plot_results(reference, recovered, audioRate, receiverHz, phaseErrorDeg, ...
        inputSNRdB, frequencyOffsetHz(2), options.OutputDirectory);

    if options.PlayAudio
        % Use one gain at 48 kHz so playback preserves relative amplitudes.
        playbackGain = 0.9 / max(max(abs(recovered), [], 'all'), eps);
        for receiver = 1:numel(receiverHz)
            for condition = 2:numel(inputSNRdB)
                fprintf('Playing step %d at %g dB input SNR (%g kHz).\n', ...
                    receiver + 7, inputSNRdB(condition), audioRate / 1000);
                playblocking(audioplayer(playbackGain * recovered(:, condition, receiver), audioRate));
            end
        end
    end
end

function audio = recover_audio(mixed, simulationRate, cutoff, up, down, sampleCount)
    % Discard the high-frequency mixer product and return to the audio rate.
    audio = resample(ideal_lowpass(mixed, simulationRate, cutoff), down, up);
    audio = audio(1:sampleCount);
end

function filtered = ideal_lowpass(signal, sampleRate, cutoff)
    sampleCount = numel(signal);
    cutoffBin = floor(cutoff * sampleCount / sampleRate);
    spectrum = fft(signal);
    spectrum(cutoffBin+2:sampleCount-cutoffBin) = 0;
    filtered = ifft(spectrum, 'symmetric');
end

function plot_results(reference, recovered, sampleRate, receiverHz, phaseErrorDeg, inputSNRdB, beatHz, outputDir)
    if strlength(outputDir) > 0 && ~isfolder(outputDir)
        mkdir(outputDir);
    end

    sampleCount = numel(reference);
    t = (0:sampleCount-1)' / sampleRate;
    f = (-floor(sampleCount/2):ceil(sampleCount/2)-1)' * sampleRate / sampleCount;
    visibleBins = abs(f) <= 6000;
    waveLimit = max([max(abs(reference)); max(abs(recovered), [], 'all'); eps]);

    for receiver = 1:numel(receiverHz)
        step = receiver + 7;
        fig = figure('Color', 'w', 'Position', [100 70 930 780]);
        tiles = tiledlayout(fig, 3, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
        title(tiles, sprintf('Step %d  |  Receiver %.1f kHz, phase %+g°', ...
            step, receiverHz(receiver)/1000, phaseErrorDeg(receiver)));

        for condition = 2:numel(inputSNRdB)
            signal = recovered(:, condition, receiver);
            label = sprintf('%g dB input SNR', inputSNRdB(condition));
            nexttile(tiles);
            plot(t, signal); grid on;
            title(label); xlabel('Time (s)'); ylabel('Amplitude');
            ylim(1.05 * waveLimit * [-1 1]);

            nexttile(tiles);
            spectrum = abs(fftshift(fft(signal))) / sampleCount;
            plot(f(visibleBins)/1000, 20*log10(max(spectrum(visibleBins), 1e-8))); grid on;
            title(label); xlabel('Frequency (kHz)'); ylabel('Magnitude (dBFS)');
            xlim([-6 6]); ylim([-125 0]);
        end

        if strlength(outputDir) > 0
            exportgraphics(fig, fullfile(outputDir, sprintf('step_%d.png', step)), 'Resolution', 180);
        end
    end

    % Compare noiseless outputs near a speech peak over several beat periods.
    [~, peak] = max(abs(reference));
    zoom = abs(t - t(peak)) <= 2/beatHz;
    fig = figure('Color', 'w', 'Position', [120 90 930 610]);
    tiles = tiledlayout(fig, 2, 1, 'TileSpacing', 'compact', 'Padding', 'compact');
    title(tiles, 'Noiseless oscillator mismatch');

    nexttile(tiles);
    plot(1000*t(zoom), recovered(zoom, 1, 1), 1000*t(zoom), recovered(zoom, 1, 2)); grid on;
    title('Step 9 | +100 Hz oscillator offset');
    ylabel('Amplitude'); xlabel('Time (ms)');
    legend('Synchronized', 'Frequency offset', 'Location', 'best');

    nexttile(tiles);
    plot(1000*t(zoom), recovered(zoom, 1, 1), 1000*t(zoom), recovered(zoom, 1, 3)); grid on;
    title('Step 10 | +20° oscillator phase error');
    ylabel('Amplitude'); xlabel('Time (ms)');
    legend('Synchronized', 'Phase error', 'Location', 'best');

    if strlength(outputDir) > 0
        exportgraphics(fig, fullfile(outputDir, 'noiseless_comparison.png'), 'Resolution', 180);
    end
end
