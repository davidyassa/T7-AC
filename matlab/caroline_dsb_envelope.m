function caroline_dsb_envelope(varargin)
% Caroline | DSB transmission and envelope detection
% Call with no arguments for the default audio, or pass a local audio path.
% Needs the Signal Processing Toolbox (resample, hilbert).

    [message, settings] = assignment_setup(varargin{:});
    fprintf('Loaded %d samples at %g kHz.\n', ...
        numel(message), settings.audioSampleRate / 1000);

    Fs_audio = settings.audioSampleRate;     % audio sampling frequency (Hz)
    Fcut     = settings.basebandCutoffHz;    % ideal lowpass cutoff (4 kHz)
    Fc       = settings.carrierHz;           % carrier frequency (100 kHz)
    Fs       = settings.simulationSampleRate; % 5*Fc = 500 kHz

    x = message;                             % mono column from assignment_setup

    %% Step 1: Spectrum of the loaded audio
    [f, X] = get_spectrum(x, Fs_audio);

    figure;
    plot(f/1000, abs(X)); grid on;
    title('Spectrum of the original audio');
    xlabel('Frequency (kHz)'); ylabel('|X(f)|');
    print(gcf, '-dpng', '-r200', 'fig1_original_spectrum.png');

    %% Steps 2-3: Ideal lowpass filter at 4 kHz
    X_filt = X;
    X_filt(abs(f) > Fcut) = 0;               % remove everything above 4 kHz

    N = length(x);
    m = real(ifft(ifftshift(X_filt)*N));     % back to the time domain
    t_audio = (0:N-1)'/Fs_audio;

    figure;
    subplot(2,1,1);
    plot(t_audio, m); grid on;
    title('Filtered audio (time domain)');
    xlabel('Time (s)'); ylabel('m(t)');
    subplot(2,1,2);
    plot(f/1000, abs(X_filt)); grid on; xlim([-8 8]);
    title('Filtered audio (frequency domain)');
    xlabel('Frequency (kHz)'); ylabel('|M(f)|');
    print(gcf, '-dpng', '-r200', 'fig2_filtered.png');

    %% Step 4: Play the filtered audio and measure the error
    err = 100*sum((x - m).^2)/sum(x.^2);
    fprintf('Energy removed by the filter: %.2f %%\n', err);

    sound(m, Fs_audio);
    pause(N/Fs_audio + 1);

    %% Step 5: DSB-SC and DSB-TC modulation
    m_up = resample(m, Fs, Fs_audio);        % 48 kHz -> 500 kHz
    t = (0:length(m_up)-1)'/Fs;
    carrier = cos(2*pi*Fc*t);

    A = 2*max(abs(m_up));                    % DC bias, modulation index = 0.5

    s_sc = m_up .* carrier;                  % suppressed carrier
    s_tc = (A + m_up) .* carrier;            % transmitted carrier

    [f_mod, S_sc] = get_spectrum(s_sc, Fs);
    [~,     S_tc] = get_spectrum(s_tc, Fs);

    figure;
    subplot(2,1,1);
    plot(f_mod/1000, abs(S_sc)); grid on; xlim([-120 120]);
    title('DSB-SC spectrum');
    xlabel('Frequency (kHz)'); ylabel('|S(f)|');
    subplot(2,1,2);
    plot(f_mod/1000, abs(S_tc)); grid on; xlim([-120 120]);
    title('DSB-TC spectrum');
    xlabel('Frequency (kHz)'); ylabel('|S(f)|');
    print(gcf, '-dpng', '-r200', 'fig3_modulated_spectra.png');

    %% Step 6: Envelope detection (no noise)
    env_sc = abs(hilbert(s_sc));
    env_tc = abs(hilbert(s_tc));

    r_sc = env_sc - mean(env_sc);            % remove DC
    r_tc = env_tc - A;                       % remove the added bias

    %% Step 7: Go back to 48 kHz, plot and play
    y_sc = resample(r_sc, Fs_audio, Fs);
    y_tc = resample(r_tc, Fs_audio, Fs);
    t_sc = (0:length(y_sc)-1)'/Fs_audio;
    t_tc = (0:length(y_tc)-1)'/Fs_audio;

    figure;
    subplot(2,1,1);
    plot(t_sc, y_sc); grid on;
    title('DSB-SC after envelope detection');
    xlabel('Time (s)'); ylabel('Amplitude');
    subplot(2,1,2);
    plot(t_tc, y_tc); grid on;
    title('DSB-TC after envelope detection');
    xlabel('Time (s)'); ylabel('Amplitude');
    print(gcf, '-dpng', '-r200', 'fig4_received.png');

    % Zoom on 20 ms around the loudest point to see the distortion
    [~, k] = max(abs(m));
    window = [t_audio(k)-0.01, t_audio(k)+0.01];

    figure;
    subplot(2,1,1);
    plot(t_audio, m, t_sc, y_sc); grid on; xlim(window);
    title('DSB-SC: original vs received (zoomed)');
    xlabel('Time (s)'); legend('Original', 'Received');
    subplot(2,1,2);
    plot(t_audio, m, t_tc, y_tc); grid on; xlim(window);
    title('DSB-TC: original vs received (zoomed)');
    xlabel('Time (s)'); legend('Original', 'Received');
    print(gcf, '-dpng', '-r200', 'fig5_zoom_comparison.png');

    disp('Playing DSB-SC output...');
    sound(y_sc, Fs_audio);
    pause(length(y_sc)/Fs_audio + 1);

    disp('Playing DSB-TC output...');
    sound(y_tc, Fs_audio);
end

%% Local function: centered spectrum
function [f, X] = get_spectrum(x, Fs)
    N = length(x);
    X = fftshift(fft(x))/N;
    f = (-floor(N/2):ceil(N/2)-1)'*Fs/N;
end
