function omar_narrowband_fm(varargin)
% Omar | Narrowband FM and final assembly
% Call with no arguments for the default audio, or pass a local audio path.

    [message, settings] = assignment_setup(varargin{:});
    fprintf('Loaded %d samples at %g kHz.\n', ...
        numel(message), settings.audioSampleRate / 1000);

    % Extract shared settings (with standard fallbacks)
    Fs = get_setting_or_default(settings, {'audioSampleRate', 'Fs'}, 48e3);
    Fc = get_setting_or_default(settings, {'carrierFreq', 'Fc'}, 100e3);
    Fs_mod = get_setting_or_default(settings, {'simSampleRate', 'Fs_mod'}, 5 * Fc);
    bw = get_setting_or_default(settings, {'basebandBw', 'bw'}, 4000);

    %% Stage 1: Original audio & spectrum
    x = double(message(:, 1));
    x = x(:);
    N = numel(x);
    t = (0:N-1)' / Fs;

    k = (-floor(N/2):(ceil(N/2)-1))';
    f = k * (Fs / N);
    X_orig = fftshift(fft(x)) / N;

    figure('Name', 'Exp 3 - Stage 1: Original Audio');
    subplot(2,1,1);
    plot(t, x); grid on;
    title('Original Audio (Time Domain)');
    xlabel('Time (s)'); ylabel('Amplitude');

    subplot(2,1,2);
    plot(f/1e3, abs(X_orig)); grid on;
    title('Original Audio Spectrum (Before Filtering)');
    xlabel('Frequency (kHz)'); ylabel('|X(f)|');
    drawnow;

    %% Stage 2: Ideal 4 kHz low-pass filter & playback
    H_ideal = double(abs(f) <= bw);
    X_filt = X_orig .* H_ideal;
    x_filt = real(ifft(ifftshift(X_filt * N)));

    figure('Name', 'Exp 3 - Stage 2: Filtered Audio (4 kHz)');
    subplot(2,1,1);
    plot(t, x_filt); grid on;
    title('Filtered Audio (Time Domain)');
    xlabel('Time (s)'); ylabel('Amplitude');

    subplot(2,1,2);
    plot(f/1e3, abs(X_filt)); grid on;
    xlim([-10 10]);
    title('Filtered Audio Spectrum (Cutoff = 4 kHz)');
    xlabel('Frequency (kHz)'); ylabel('|X_{filt}(f)|');
    drawnow;

    clear sound;
    sound(x_filt, Fs);
    pause(length(x_filt)/Fs + 0.3);

    %% Stage 3: Resample to 500 kHz (Fs_mod = 5 * Fc)
    m = resample(x_filt, Fs_mod, Fs);
    m = m(:);
    N_mod = numel(m);
    t_mod = (0:N_mod-1)' / Fs_mod;

    k_mod = (-floor(N_mod/2):(ceil(N_mod/2)-1))';
    f_mod = k_mod * (Fs_mod / N_mod);
    M_upsampled = fftshift(fft(m)) / N_mod;

    figure('Name', 'Exp 3 - Stage 3: Upsampled Message');
    subplot(2,1,1);
    plot(t_mod, m); grid on;
    title('Upsampled Message (Time Domain)');
    xlabel('Time (s)'); ylabel('Amplitude');

    subplot(2,1,2);
    plot(f_mod/1e3, abs(M_upsampled)); grid on;
    xlim([-10 10]);
    title('Upsampled Message Spectrum (0 Hz)');
    xlabel('Frequency (kHz)'); ylabel('|M(f)|');
    drawnow;

    %% Stage 4: NBFM generation & spectrum
    % Small modulation index (beta << 1) for Narrowband FM
    beta = 0.2;
    delta_f = beta * bw;
    max_m = max(abs(m));
    if max_m == 0
        max_m = 1;
    end
    kf = delta_f / max_m;

    phi_t = 2 * pi * kf * cumsum(m) / Fs_mod;
    s_nbfm = cos(2 * pi * Fc * t_mod + phi_t);
    S_nbfm = fftshift(fft(s_nbfm)) / N_mod;

    figure('Name', 'Exp 3 - Stage 4: NBFM Spectrum');
    plot(f_mod/1e3, abs(S_nbfm)); grid on;
    xlim([90 110]);
    title('NBFM Spectrum (\beta = 0.2, \Delta f = 800 Hz)');
    xlabel('Frequency (kHz)'); ylabel('|S_{NBFM}(f)|');
    drawnow;

    %% Stage 5: Compare NBFM spectrum with AM (DSB-TC)
    A_bias = 2 * max(abs(m));
    s_am = (A_bias + m) .* cos(2 * pi * Fc * t_mod);
    S_am = fftshift(fft(s_am)) / N_mod;

    figure('Name', 'Exp 3 - Stage 5: NBFM vs AM Spectrum');
    subplot(2,1,1);
    plot(f_mod/1e3, abs(S_nbfm)); grid on;
    xlim([90 110]);
    title('NBFM Spectrum (Carrier + Quadrature Sidebands)');
    xlabel('Frequency (kHz)'); ylabel('|S_{NBFM}(f)|');

    subplot(2,1,2);
    plot(f_mod/1e3, abs(S_am)); grid on;
    xlim([90 110]);
    title('AM (DSB-TC) Spectrum (Carrier + In-phase Sidebands)');
    xlabel('Frequency (kHz)'); ylabel('|S_{AM}(f)|');
    drawnow;

    %% Stage 6: NBFM demodulation (Differentiator + Envelope Detector)
    ds_nbfm = diff(s_nbfm) * Fs_mod;
    ds_nbfm = [ds_nbfm; ds_nbfm(end)];

    env_nbfm = abs(hilbert(ds_nbfm));
    m_rec_mod = (env_nbfm - mean(env_nbfm)) / (2 * pi * kf);

    M_rec_f = fftshift(fft(m_rec_mod)) .* double(abs(f_mod) <= bw);
    m_rec_clean = real(ifft(ifftshift(M_rec_f)));

    x_rec_nbfm = resample(m_rec_clean, Fs, Fs_mod);
    t_rec = (0:numel(x_rec_nbfm)-1)' / Fs;

    figure('Name', 'Exp 3 - Stage 6: Recovered Audio');
    subplot(2,1,1);
    plot(t, x_filt); grid on;
    title('Original Filtered Audio (4 kHz)');
    xlabel('Time (s)'); ylabel('Amplitude');

    subplot(2,1,2);
    plot(t_rec, x_rec_nbfm); grid on;
    title('Recovered Audio from NBFM');
    xlabel('Time (s)'); ylabel('Amplitude');
    drawnow;

    clear sound;
    sound(x_rec_nbfm, Fs);
end

function val = get_setting_or_default(s, names, default_val)
    val = default_val;
    if ~isstruct(s)
        return;
    end
    for i = 1:numel(names)
        if isfield(s, names{i}) && ~isempty(s.(names{i}))
            val = s.(names{i});
            return;
        end
    end
end
