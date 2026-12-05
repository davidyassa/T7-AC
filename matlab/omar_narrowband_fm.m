function omar_narrowband_fm(varargin)
% Omar | Narrowband FM and final assembly
% Call with no arguments for the default audio, or pass a local audio path.

    [message, settings] = assignment_setup(varargin{:});
    fprintf('Loaded %d samples at %g kHz.\n', ...
        numel(message), settings.audioSampleRate / 1000);

    % TODO: Prepare the filtered audio. Choose and justify a narrowband FM setting and plot the modulated spectrum.
    % TODO: Recover the message without noise using differentiation and envelope detection. Plot the recovered waveform.
    % TODO: Compare the narrowband FM spectrum with AM in your report section.
end
