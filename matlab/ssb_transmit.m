function [dsb, lsb, carrier, mask] = ssb_transmit(signal)
%SSB_TRANSMIT Select the LSB of the course DSB-SC waveform with an ideal filter.

    carrier = cos(2*pi*signal.settings.carrierHz*signal.time);
    dsb = signal.baseband .* carrier;
    halfWidth = floor(signal.settings.basebandCutoffHz * ...
        numel(carrier) / signal.settings.simulationSampleRate);
    mask = abs(signal.bins) >= signal.carrierBin-halfWidth & ...
        abs(signal.bins) < signal.carrierBin;
    lsb = ifft(ifftshift(fftshift(fft(dsb)) .* mask), 'symmetric');
end
