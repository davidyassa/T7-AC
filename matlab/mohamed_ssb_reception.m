function mohamed_ssb_reception(varargin)
% Mohamed | SSB noise and envelope detection
% Call with no arguments for the default audio, or pass a local audio path.

    [message, settings] = assignment_setup(varargin{:});
    fprintf('Loaded %d samples at %g kHz.\n', ...
        numel(message), settings.audioSampleRate / 1000);

    % TODO: Generate the ideal-filtered SSB-SC lower sideband locally. Recover it coherently at 0, 10, and 30 dB SNR.
    % TODO: Plot and play the recovered audio for each SNR.
    % TODO: Generate and plot SSB-TC. Recover it by noiseless envelope detection and plot and play the received audio.
end
