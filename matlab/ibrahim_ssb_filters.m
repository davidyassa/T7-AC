function result = ibrahim_ssb_filters(audioPath, options)
%IBRAHIM_SSB_FILTERS Experiment 2, steps 1–7.
% Call with no arguments for the course WAV. PlayAudio=false and Plot=false
% are useful for unattended runs. The result contains the unscaled samples.

    arguments
        audioPath (1,1) string = ""
        options.PlayAudio (1,1) logical = true
        options.Plot (1,1) logical = true
    end

    signal = modulation_baseband(audioPath);
    settings = signal.settings;
    audioRate = settings.audioSampleRate;
    rfRate = settings.simulationSampleRate;
    cutoff = settings.basebandCutoffHz;
    fc = settings.carrierHz;
    sampleCount = numel(signal.original);
    [dsb, ideal, carrier, mask] = ssb_transmit(signal);

    % A single retained sideband has half the baseband amplitude after a
    % 2*cos mixer. Use 4*cos to match the original message scale.
    idealMixed = 4 * ideal .* carrier;
    idealBaseband = ifft(ifftshift(fftshift(fft(idealMixed)) .* signal.lowpass), 'symmetric');
    idealAudio = resample(idealBaseband, signal.down, signal.up);
    idealAudio = idealAudio(1:sampleCount);

    % The bandpass transformation doubles the prototype order.
    [z, p, k] = butter(2, [fc-cutoff, fc]/(rfRate/2), 'bandpass');
    [bandpass, bandpassGain] = zp2sos(z, p, k);
    practical = sosfilt(bandpass, bandpassGain * dsb);
    practicalMixed = 4 * practical .* carrier;
    [zLow, pLow, kLow] = butter(4, cutoff/(rfRate/2), 'low');
    [lowpass, lowpassGain] = zp2sos(zLow, pLow, kLow);
    practicalBaseband = sosfilt(lowpass, lowpassGain * practicalMixed);
    practicalAudio = resample(practicalBaseband, signal.down, signal.up);
    practicalAudio = practicalAudio(1:sampleCount);

    practicalSpectrum = fftshift(fft(practical));
    upper = signal.frequency > fc & signal.frequency <= fc+cutoff;
    lower = mask & signal.frequency > 0;
    practicalUSBdB = 10*log10(sum(abs(practicalSpectrum(upper)).^2) / ...
        max(sum(abs(practicalSpectrum(lower)).^2), realmin));
    refNorm = max(norm(signal.filtered), eps);
    result.settings = settings;
    result.metrics = struct('bandpassOrder', numel(p), ...
        'practicalUSBToLSBdB', practicalUSBdB, ...
        'idealRelativeRMSEPercent', 100*norm(idealAudio-signal.filtered)/refNorm, ...
        'practicalRelativeRMSEPercent', 100*norm(practicalAudio-signal.filtered)/refNorm);
    result.audio = struct('original', signal.original, 'filtered', signal.filtered, ...
        'idealRecovered', idealAudio, 'butterworthRecovered', practicalAudio);
    result.rf = struct('resampledMessage', signal.upsampled, 'baseband', signal.baseband, ...
        'carrier', carrier, 'dsbSC', dsb, 'idealSSBSC', ideal, ...
        'idealMixerOutput', idealMixed, 'idealBaseband', idealBaseband, ...
        'butterworthSSBSC', practical, 'butterworthMixerOutput', practicalMixed, ...
        'butterworthBaseband', practicalBaseband);
    fprintf('SSB 1-7: ideal recovery error %.3f%%; %d-pole Butterworth USB/LSB %.2f dB.\n', ...
        result.metrics.idealRelativeRMSEPercent, result.metrics.bandpassOrder, practicalUSBdB);

    if options.Plot
        audioBand = [-2, 2]*cutoff;
        rfBand = fc + audioBand;
        modulation_plot(signal.original, audioRate, 'SSB 1 Original audio', [-1, 1]*audioRate/2, 8);
        modulation_plot(signal.filtered, audioRate, 'SSB 2-3 Filtered message', audioBand, 8);
        modulation_plot(dsb, rfRate, 'SSB 4 DSB-SC', rfBand, 0.00025);
        modulation_plot(ideal, rfRate, 'SSB 5 Ideal lower sideband', rfBand, 0.00025);
        modulation_plot(idealAudio, audioRate, 'SSB 6 Ideal coherent recovery', audioBand, 8);
        modulation_plot(practical, rfRate, 'SSB 7 Fourth-order Butterworth lower sideband', rfBand, 0.00025);
        modulation_plot(practicalAudio, audioRate, 'SSB 7 Butterworth coherent recovery', audioBand, 8);
    end

    if options.PlayAudio
        gain = 0.9/max(max(abs([signal.filtered, idealAudio, practicalAudio]), [], 'all'), eps);
        playblocking(audioplayer(gain*signal.filtered, audioRate));
        playblocking(audioplayer(gain*idealAudio, audioRate));
        playblocking(audioplayer(gain*practicalAudio, audioRate));
    end
end
