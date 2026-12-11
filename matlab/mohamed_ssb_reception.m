function mohamed_ssb_reception(varargin)
% MOHAMED_SSB_RECEPTION SSB noise and envelope detection
%   Call with no arguments for default audio, or pass a local audio path.

    [message, settings] = assignment_setup(varargin{:});
    fprintf('Loaded %d samples at %g kHz.\n', ...
        numel(message), settings.audioSampleRate / 1000);

    m = double(message(:));
    pk = max(abs(m));
    if pk > 0
        m = m / pk;
    end

    fs_msg = settings.audioSampleRate;
    fs     = get_opt(settings, {'simulationSampleRate', 'passSampleRate', 'fs', 'sampleRate'}, 500e3);
    fc     = get_opt(settings, {'carrierHz', 'carrierFreq', 'fc', 'fCarrier'}, 100e3);
    W      = get_opt(settings, {'basebandCutoffHz', 'messageBandwidth', 'bandwidth', 'W', 'maxFreq'}, 4e3);
    Ac     = get_opt(settings, {'carrierAmplitude', 'Ac', 'carrierAmp'}, 1.0);

    if fs ~= fs_msg
        [p, q] = rat(fs / fs_msg, 1e-6);
        m = resample(m, p, q);
    end

    N  = numel(m);
    df = fs / N;
    t  = (0:N-1).' / fs;

    % Match MATLAB's FFT bin order: [0 .. +fs/2) followed by [-fs/2 .. -df]
    k = (0:N-1).';
    f = k * df;
    neg_idx = k > floor((N - 1) / 2);
    f(neg_idx) = f(neg_idx) - fs;

    lp_mask  = abs(f) <= W;
    lsb_mask = ((f >= (fc - W)) & (f <= fc)) | ((f <= -(fc - W)) & (f >= -fc));

    % Band-limit message once and normalize peak
    m_bl = real(ifft(fft(m) .* lp_mask));
    m_bl_pk = max(abs(m_bl));
    if m_bl_pk > 0
        m_bl = m_bl / m_bl_pk;
    end

    % 1. Ideal LSB SSB-SC
    s_dsb    = Ac * m_bl .* cos(2 * pi * fc * t);
    S_ssb_sc = fft(s_dsb) .* lsb_mask;
    s_ssb_sc = real(ifft(S_ssb_sc));
    plot_pair(t, s_ssb_sc, f, S_ssb_sc, 'SSB-SC (LSB)');

    % 2. Coherent recovery at 0, 10, and 30 dB SNR
    sig_pow = mean(abs(s_ssb_sc).^2);
    for snr_db = [0, 10, 30]
        noise_pow = sig_pow / (10^(snr_db / 10));
        r_noisy   = s_ssb_sc + sqrt(noise_pow) * randn(size(s_ssb_sc));

        M_rec = fft(2 * r_noisy .* cos(2 * pi * fc * t)) .* lp_mask;
        m_rec = real(ifft(M_rec));

        plot_pair(t, m_rec, f, M_rec, sprintf('Coherent SSB-SC (%d dB)', snr_db));
        play_norm(m_rec, fs, fs_msg);
    end

    % 3. Ideal LSB SSB-TC + noiseless envelope detection
    bias     = 2 * max(abs(m_bl));
    s_dsb_tc = Ac * (bias + m_bl) .* cos(2 * pi * fc * t);
    tc_mask  = lsb_mask | (abs(abs(f) - fc) <= (0.5 * df + eps));
    S_ssb_tc = fft(s_dsb_tc) .* tc_mask;
    s_ssb_tc = real(ifft(S_ssb_tc));
    plot_pair(t, s_ssb_tc, f, S_ssb_tc, 'SSB-TC (LSB + Carrier)');

    env_ac = abs(hilbert(s_ssb_tc));
    env_ac = env_ac - mean(env_ac);
    M_env  = fft(env_ac) .* lp_mask;
    m_env  = real(ifft(M_env));

    plot_pair(t, m_env, f, M_env, 'SSB-TC Envelope Recovered');
    play_norm(m_env, fs, fs_msg);
end

function plot_pair(t, x, f, X_f, ttl)
    figure('Name', ttl, 'NumberTitle', 'off');
    subplot(2, 1, 1);
    plot(t, x);
    grid on;
    xlabel('Time (s)');
    ylabel('Amp');
    title([ttl ' - Time']);

    f_s    = fftshift(f) / 1e3;
    mag_s  = fftshift(abs(X_f));
    mag_db = 20 * log10(mag_s / max(max(mag_s), eps) + eps);

    subplot(2, 1, 2);
    plot(f_s, mag_db);
    grid on;
    xlabel('Freq (kHz)');
    ylabel('dB');
    title([ttl ' - Spectrum']);
end

function play_norm(x, fs_in, fs_out)
    if fs_in ~= fs_out
        [p, q] = rat(fs_out / fs_in, 1e-6);
        x = resample(x, p, q);
    end
    pk = max(abs(x));
    if pk > 0
        x = 0.9 * x / pk;
    end
    playblocking(audioplayer(x, fs_out));
end

function v = get_opt(s, keys, default_v)
    v = default_v;
    if ~isstruct(s), return; end
    for k = keys
        if isfield(s, k{1}) && ~isempty(s.(k{1}))
            v = s.(k{1});
            return;
        end
    end
end
