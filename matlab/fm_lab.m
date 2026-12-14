function result = fm_lab(mode, audioPath, options)
%FM_LAB Simulate and recover one FM setting using the common course message.

    arguments
        mode (1,1) string {mustBeMember(mode, ["narrowband", "wideband"])}
        audioPath (1,1) string = ""
        options.PlayAudio (1,1) logical = true
        options.Plot (1,1) logical = true
    end

    signal = modulation_baseband(audioPath);
    settings = signal.settings;
    fs = settings.simulationSampleRate;
    fc = settings.carrierHz;
    bw = settings.basebandCutoffHz;
    n = numel(signal.baseband);
    messagePeak = max(max(abs(signal.baseband)), eps);
    deviationLimit = 0.8*min(fc, fs/2-fc);
    integral = [0; cumsum(signal.baseband)] / fs;
    % Close the phase at the record boundary and center its excursion.
    integral = integral - (0:n)'/n * integral(end);
    integral = integral - (max(integral) + min(integral))/2;

    if mode == "narrowband"
        % Also bound the actual phase excursion. A speech spectrum extends
        % far below its cutoff, where a deviation-to-cutoff ratio is insufficient.
        sensitivity = min(0.2*bw/messagePeak, 0.25/max(2*pi*max(abs(integral)), eps));
        caption = 'Narrowband FM';
    else
        deviation = min(5*bw, deviationLimit);
        sensitivity = deviation/messagePeak;
        caption = 'Wideband FM';
    end

    phase = 2*pi*sensitivity*integral;
    carrierPhase = 2*pi*fc*signal.time;
    fm = cos(carrierPhase + phase(1:n));

    % The periodic forward difference is centered between samples and its
    % envelope is 2*Fs*sin(pi*fInstantaneous/Fs). Invert that response before
    % removing the carrier to avoid the discrete differentiator's gain error.
    derivative = fs * diff([fm; fm(1)]);
    envelope = abs(hilbert(derivative));
    estimatedFrequency = (fs/pi) * asin(min(envelope/(2*fs), 1));
    rawBaseband = (estimatedFrequency - fc) / sensitivity;
    cleanBaseband = ifft(ifftshift(fftshift(fft(rawBaseband)) .* signal.lowpass), 'symmetric');
    recovered = resample(cleanBaseband, signal.down, signal.up);
    recovered = recovered(1:numel(signal.filtered));

    referenceScale = max(norm(signal.filtered), eps);
    peakDeviation = sensitivity * max(abs(signal.baseband));
    positive = signal.frequency > 0;
    frequency = signal.frequency(positive);
    spectrum = fftshift(fft(fm));
    magnitude = abs(spectrum(positive))/n;
    clear spectrum
    power = magnitude.^2;
    occupied = occupied_bandwidth(frequency, power, [0.99, 0.999, 0.9999]);
    [~, carrierIndex] = min(abs(frequency-fc));
    power(carrierIndex) = 0;
    sidebands = occupied_bandwidth(frequency, power, 0.99);
    result.settings = settings;
    result.metrics = struct('peakDeviationHz', peakDeviation, 'deviationRatio', peakDeviation/bw, ...
        'peakPhaseRad', max(abs(phase)), 'occupied99Hz', occupied(1), ...
        'occupied99_9Hz', occupied(2), 'occupied99_99Hz', occupied(3), ...
        'sideband99Hz', sidebands, ...
        'recoveredGain', dot(recovered,signal.filtered)/max(dot(signal.filtered,signal.filtered), eps), ...
        'recoveryRelativeRMSEPercent', 100*norm(recovered-signal.filtered)/referenceScale);
    result.audio = struct('original', signal.original, 'filtered', signal.filtered, 'recovered', recovered);
    result.rf = struct('resampledMessage', signal.upsampled, 'baseband', signal.baseband, ...
        'modulationPhaseRad', phase(1:n), 'transmittedFM', fm, 'differentiatedFM', derivative, ...
        'derivativeEnvelope', envelope, 'transmittedInstantaneousHz', fc+sensitivity*signal.baseband, ...
        'estimatedInstantaneousHz', estimatedFrequency, ...
        'demodulatedBeforeLowpass', rawBaseband, 'demodulatedBaseband', cleanBaseband);

    if mode == "narrowband"
        carrier = cos(carrierPhase);
        am = (1 + 0.5*signal.baseband/messagePeak) .* carrier;
        firstOrder = carrier - phase(1:n).*sin(carrierPhase);
        result.rf.amReference = am;
        result.rf.firstOrderFM = firstOrder;
        result.metrics.firstOrderRelativeRMSEPercent = 100*norm(firstOrder-fm)/max(norm(fm), eps);
    else
        % Keep Rokaia's deviation-ratio sweep. The actual narrowband run
        % separately limits the speech phase and appears in the comparison.
        [betas, sweepBandwidth, sweepWaveforms] = beta_sweep(carrierPhase, integral(1:n), ...
            messagePeak, frequency, positive, fm, magnitude, signal, deviationLimit, options.Plot);
        result.metrics.sweepBeta = betas;
        result.metrics.sweepOccupied99_99Hz = sweepBandwidth;
        result.metrics.sweepCarsonHz = 2*(betas+1)*bw;
        result.rf.sweepTransmittedFM = sweepWaveforms;
    end
    fprintf('%s: deviation %.2f Hz, peak phase %.3f rad, recovery error %.3f%%.\n', ...
        caption, peakDeviation, result.metrics.peakPhaseRad, result.metrics.recoveryRelativeRMSEPercent);
    fprintf('Occupied bandwidth at 99%% / 99.9%% / 99.99%%: %.2f / %.2f / %.2f Hz.\n', occupied);

    if options.Plot
        audioBand = [-2, 2]*bw;
        rfHalfSpan = max(2*bw, peakDeviation+bw)*1.15;
        modulation_plot(signal.original, settings.audioSampleRate, [caption ' original audio'], ...
            [-1, 1]*settings.audioSampleRate/2, 8);
        modulation_plot(signal.filtered, settings.audioSampleRate, [caption ' filtered message'], audioBand, 8);
        modulation_plot(fm, fs, [caption ' transmitted signal'], fc+[-1, 1]*rfHalfSpan, 0.00025);
        modulation_plot(recovered, settings.audioSampleRate, [caption ' recovered audio'], audioBand, 8);
        if mode == "narrowband"
            modulation_plot(am, fs, 'AM reference for narrowband FM', fc+audioBand, 0.00025);
        end
    end

    if options.PlayAudio
        gain = 0.9/max(max(abs([signal.filtered, recovered]), [], 'all'), eps);
        playblocking(audioplayer(gain*signal.filtered, settings.audioSampleRate));
        playblocking(audioplayer(gain*recovered, settings.audioSampleRate));
    end
end

function hz = occupied_bandwidth(frequency, power, fractions)
    total = sum(power);
    hz = zeros(size(fractions));
    if total <= 0
        return
    end
    cumulative = cumsum(power)/total;
    for index = 1:numel(fractions)
        tail = (1-fractions(index))/2;
        lo = find(cumulative >= tail, 1);
        hi = find(cumulative >= 1-tail, 1);
        hz(index) = frequency(hi)-frequency(lo);
    end
end

function [betas, bandwidth, waveforms] = beta_sweep(carrierPhase, integral, messagePeak, ...
        frequency, positive, mainWaveform, mainMagnitude, signal, limit, makePlot)
    bw = signal.settings.basebandCutoffHz;
    fc = signal.settings.carrierHz;
    betas = [0.1, 1, 5, 10];
    betas = betas(betas*bw <= limit);
    bandwidth = zeros(size(betas));
    waveforms = zeros(numel(integral), numel(betas), 'single');
    if makePlot && ~isempty(betas)
        fig = figure('Name', 'Wideband FM deviation sweep', 'NumberTitle', 'off', ...
            'Color', 'white', 'Position', [80, 80, 860, 650]);
        tiles = tiledlayout(fig, numel(betas), 1, 'TileSpacing', 'compact', 'Padding', 'compact');
        title(tiles, 'Wideband FM deviation sweep', 'Color', [0.12, 0.18, 0.23]);
        span = 1.15*(max(betas)+1)*bw;
        view = abs(frequency-fc) <= span;
    end
    for index = 1:numel(betas)
        beta = betas(index);
        if beta == 5
            waveform = mainWaveform;
            magnitude = mainMagnitude;
        else
            phase = (2*pi*beta*bw/messagePeak)*integral;
            waveform = cos(carrierPhase+phase);
            spectrum = fftshift(fft(waveform));
            magnitude = abs(spectrum(positive))/numel(integral);
        end
        waveforms(:,index) = single(waveform);
        bandwidth(index) = occupied_bandwidth(frequency, magnitude.^2, 0.9999);
        if makePlot
            axes = nexttile(tiles);
            plot(axes, frequency(view)/1000, 20*log10(max(magnitude(view), 1e-8)), ...
                'Color', [0.04, 0.35, 0.55]);
            set(axes, 'Color', 'white', 'XColor', [0.12, 0.18, 0.23], 'YColor', [0.12, 0.18, 0.23]);
            grid(axes, 'on');
            title(axes, sprintf('Ratio %.1f, 99.99%% bandwidth %.2f kHz', beta, bandwidth(index)/1000));
            xlim(axes, (fc+[-span, span])/1000);
            ylabel(axes, 'dBFS');
        end
    end
    if makePlot && ~isempty(betas)
        xlabel(axes, 'Frequency (kHz)');
    end
end
