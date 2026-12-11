function [message, settings] = assignment_setup(audioPath)
%ASSIGNMENT_SETUP Load the course audio and return common simulation settings.

    if nargin == 0
        projectRoot = fileparts(fileparts(mfilename('fullpath')));
        audioPath = fullfile(projectRoot, 'data', 'assignment_audio.wav');
    end

    if ~isfile(audioPath)
        error('assignment:MissingAudio', ...
            'Audio file not found: %s. See the project README.md for setup.', audioPath);
    end

    [audio, audioSampleRate] = audioread(audioPath);
    if audioSampleRate ~= 48000
        error('assignment:UnexpectedSampleRate', ...
            'Expected 48000 Hz assignment audio, received %g Hz.', audioSampleRate);
    end

    % Average channels so all six entry points use the same mono input.
    message = mean(audio, 2);
    settings.audioSampleRate = audioSampleRate;
    settings.basebandCutoffHz = 4000;
    settings.carrierHz = 100000;
    settings.simulationSampleRate = 5 * settings.carrierHz;
end
