function caroline_dsb_envelope(varargin)
% Caroline | DSB transmission and envelope detection
% Call with no arguments for the default audio, or pass a local audio path.

    [message, settings] = assignment_setup(varargin{:});
    fprintf('Loaded %d samples at %g kHz.\n', ...
        numel(message), settings.audioSampleRate / 1000);

    % TODO: Plot the original spectrum. Apply an ideal 4 kHz low-pass filter and plot and play the filtered audio.
    % TODO: Resample and generate DSB-SC and DSB-TC. Plot the transmitted spectra.
    % TODO: Apply noiseless envelope detection to both cases. Plot and play the recovered audio and compare the results.
end
