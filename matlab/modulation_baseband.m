function signal = modulation_baseband(audioPath)
%MODULATION_BASEBAND Prepare the common 4 kHz message and a periodic RF record.

    if strlength(audioPath) == 0
        [original, settings] = assignment_setup();
    else
        [original, settings] = assignment_setup(audioPath);
    end
    audioRate = settings.audioSampleRate;
    rfRate = settings.simulationSampleRate;
    cutoff = settings.basebandCutoffHz;
    carrier = settings.carrierHz;
    [up, down] = rat(rfRate / audioRate);

    audioBins = (-floor(numel(original)/2):ceil(numel(original)/2)-1)';
    audioMask = abs(audioBins) * audioRate / numel(original) <= cutoff;
    audioSpectrum = fftshift(fft(original - mean(original)));
    filtered = ifft(ifftshift(audioSpectrum .* audioMask), 'symmetric');
    upsampled = resample(filtered, up, down);

    % Use a whole number of carrier periods and remove the residual DC.
    % This keeps the known carrier and the baseband masks on the same FFT grid.
    [cycles, period] = rat(carrier / rfRate);
    sampleCount = ceil(numel(upsampled) / period) * period;
    padded = [upsampled; zeros(sampleCount-numel(upsampled), 1)];
    bins = (-floor(sampleCount/2):ceil(sampleCount/2)-1)';
    frequency = bins * rfRate / sampleCount;
    lowpass = abs(frequency) <= cutoff;
    baseband = ifft(ifftshift(fftshift(fft(padded-mean(padded))) .* lowpass), 'symmetric');

    signal = struct('settings', settings, 'original', original, ...
        'filtered', filtered, 'upsampled', upsampled, 'baseband', baseband, ...
        'time', (0:sampleCount-1)' / rfRate, 'frequency', frequency, ...
        'lowpass', lowpass, 'carrierBin', cycles * (sampleCount / period), ...
        'bins', bins, 'up', up, 'down', down);
end
