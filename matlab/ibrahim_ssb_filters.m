function ibrahim_ssb_filters(varargin)
% Ibrahim | SSB ideal and Butterworth filters
% Call with no arguments for the default audio, or pass a local audio path.

    [message, settings] = assignment_setup(varargin{:});
    fprintf('Loaded %d samples at %g kHz.\n', ...
        numel(message), settings.audioSampleRate / 1000);

    % TODO: Prepare the filtered audio. Generate DSB-SC and plot the original audio and DSB-SC spectra.
    % TODO: Extract the lower sideband with the ideal filter and the fourth-order Butterworth filter. Plot both SSB spectra.
    % TODO: Coherently recover both cases without noise. Plot and play the recovered audio and compare the filters.
end
