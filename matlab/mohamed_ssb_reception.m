function result = mohamed_ssb_reception(audioPath, options)
%MOHAMED_SSB_RECEPTION Experiment 2, steps 8–9.
% Call with no arguments for the course WAV. PlayAudio=false and Plot=false
% are useful for unattended runs. Audio playback uses one gain for all cases.

    arguments
        audioPath (1,1) string = ""
        options.PlayAudio (1,1) logical = true
        options.Plot (1,1) logical = true
    end

    signal = modulation_baseband(audioPath);
    settings = signal.settings;
    rfRate = settings.simulationSampleRate;
    audioRate = settings.audioSampleRate;
    fc = settings.carrierHz;
    sampleCount = numel(signal.original);
    [dsb, ssbSC, carrier] = ssb_transmit(signal);

    snrTarget = [0, 10, 30];
    powerSC = mean(ssbSC.^2);
    stream = RandStream('mt19937ar', 'Seed', 218);
    unitNoise = randn(stream, size(ssbSC));
    unitNoise = unitNoise / sqrt(mean(unitNoise.^2));
    noise = unitNoise * sqrt(powerSC * 10.^(-snrTarget/10));
    received = ssbSC + noise;
    measuredSNR = 10*log10(powerSC ./ max(mean(noise.^2, 1), realmin));
    mixed = 4 * received .* carrier;
    recoveredRF = ifft(ifftshift(fftshift(fft(mixed, [], 1), 1) .* signal.lowpass, 1), ...
        'symmetric');
    recovered = resample(recoveredRF, signal.down, signal.up);
    recovered = recovered(1:sampleCount, :);

    % Add the exact carrier after selecting the sideband. The bias remains
    % twice the message peak as specified. A direct SSB envelope also contains
    % a contribution from the quadrature message, even with an exact carrier.
    bias = 2 * max(abs(signal.baseband));
    transmittedCarrier = bias * carrier;
    ssbTC = ssbSC + transmittedCarrier;
    envelope = abs(hilbert(ssbTC));
    envelopeAC = envelope - mean(envelope);
    % The real part of the SSB complex envelope contains half the message.
    envelopeBaseband = 2 * ifft(ifftshift(fftshift(fft(envelopeAC)) .* signal.lowpass), 'symmetric');
    envelopeAudio = resample(envelopeBaseband, signal.down, signal.up);
    envelopeAudio = envelopeAudio(1:sampleCount);

    refNorm = max(norm(signal.filtered), eps);
    result.settings = settings;
    result.metrics = struct('targetSNRdB', snrTarget, 'measuredSNRdB', measuredSNR, ...
        'coherentRelativeRMSEPercent', 100*vecnorm(recovered-signal.filtered)/refNorm, ...
        'carrierBias', bias, 'envelopeRelativeRMSEPercent', ...
        100*norm(envelopeAudio-signal.filtered)/refNorm);
    result.audio = struct('original', signal.original, 'filtered', signal.filtered, ...
        'coherentRecovered_0_10_30dB', recovered, 'envelopeRecovered', envelopeAudio);
    result.rf = struct('resampledMessage', signal.upsampled, 'baseband', signal.baseband, ...
        'carrier', carrier, 'dsbSC', dsb, 'idealSSBSC', ssbSC, ...
        'noise_0_10_30dB', noise, 'received_0_10_30dB', received, ...
        'mixerOutput_0_10_30dB', mixed, 'coherentBaseband_0_10_30dB', recoveredRF, ...
        'transmittedCarrier', transmittedCarrier, 'ssbTC', ssbTC, ...
        'envelope', envelope, 'envelopeAC', envelopeAC, 'envelopeBaseband', envelopeBaseband);
    fprintf('SSB 8-9: coherent recovery errors %.2f / %.2f / %.2f%%; envelope error %.2f%%.\n', ...
        result.metrics.coherentRelativeRMSEPercent, result.metrics.envelopeRelativeRMSEPercent);

    if options.Plot
        audioBand = [-2, 2]*settings.basebandCutoffHz;
        rfBand = fc + audioBand;
        modulation_plot(ssbSC, rfRate, 'SSB 8 Ideal lower sideband', rfBand, 0.00025);
        for column = 1:numel(snrTarget)
            modulation_plot(recovered(:, column), audioRate, ...
                sprintf('SSB 8 Coherent recovery at %g dB', snrTarget(column)), audioBand, 8);
        end
        modulation_plot(ssbTC, rfRate, 'SSB 9 Lower sideband with transmitted carrier', rfBand, 0.00025);
        modulation_plot(envelopeAudio, audioRate, 'SSB 9 Noiseless envelope recovery', audioBand, 8);
    end

    if options.PlayAudio
        playback = [recovered, envelopeAudio];
        gain = 0.9/max(max(abs(playback), [], 'all'), eps);
        for column = 1:size(playback, 2)
            playblocking(audioplayer(gain*playback(:, column), audioRate));
        end
    end
end
