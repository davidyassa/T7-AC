function result = rokaia_wideband_fm(audioPath, options)
%ROKAIA_WIDEBAND_FM Experiment 3 wideband FM and deviation-ratio sweep.
% OutputDirectory saves the filtered and recovered WAVs and any new figures.
% Set PlayAudio=false for an unattended run.

    arguments
        audioPath (1,1) string = ""
        options.PlayAudio (1,1) logical = true
        options.Plot (1,1) logical = true
        options.OutputDirectory (1,1) string = ""
    end

    existing = findall(groot, 'Type', 'figure');
    result = fm_lab("wideband", audioPath, PlayAudio=options.PlayAudio, Plot=options.Plot);
    if strlength(options.OutputDirectory) == 0
        return
    end

    if ~isfolder(options.OutputDirectory)
        mkdir(options.OutputDirectory);
    end

    fs = result.settings.audioSampleRate;
    audio = [result.audio.filtered, result.audio.recovered];
    gain = min(1, 0.98/max(max(abs(audio), [], 'all'), eps));
    audiowrite(fullfile(options.OutputDirectory, 'filtered.wav'), gain*audio(:,1), fs, 'BitsPerSample', 24);
    audiowrite(fullfile(options.OutputDirectory, 'recovered.wav'), gain*audio(:,2), fs, 'BitsPerSample', 24);
    plots = findall(groot, 'Type', 'figure');
    for index = 1:numel(plots)
        if any(plots(index) == existing)
            continue
        end
        filename = regexprep(string(plots(index).Name), '[^a-zA-Z0-9]+', '_') + ".png";
        exportgraphics(plots(index), fullfile(options.OutputDirectory, filename), 'Resolution', 150);
    end
end
