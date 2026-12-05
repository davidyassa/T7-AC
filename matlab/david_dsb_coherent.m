function david_dsb_coherent(varargin)
% David | DSB coherent detection
% Call with no arguments for the default audio, or pass a local audio path.

    [message, settings] = assignment_setup(varargin{:});
    fprintf('Loaded %d samples at %g kHz.\n', ...
        numel(message), settings.audioSampleRate / 1000);

    % TODO: Prepare the local 4 kHz baseband and generate DSB-SC.
    % TODO: Run coherent detection at 0, 10, and 30 dB SNR. Plot and play the recovered signal for each case.
    % TODO: Test the 100.1 kHz receiver oscillator and the phase mismatch specified in step 10. Explain the observed errors.
end
