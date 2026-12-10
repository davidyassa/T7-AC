     function ibrahim_ssb_filters(varargin)
% Ibrahim | SSB ideal and Butterworth filters
% Call with no arguments for the default audio, or pass a local audio path.

    [message, settings] = assignment_setup(varargin{:});
    fprintf('Loaded %d samples at %g kHz.\n', ...
        numel(message), settings.audioSampleRate / 1000);

    %% Step 1: Load audio and plot its spectrum
    x = message;
    Fs = settings.audioSampleRate;
    x = x(:, 1);                      % Take first channel
    x = x(:);                          % Force column vector (N x 1)

    N = length(x);
    t = (0:N-1)' / Fs;                 % Column time vector (N x 1)
    k = (-floor(N/2):(ceil(N/2)-1))';  % Column index vector (N x 1)
    f = k * (Fs / N);                  % Column frequency vector in Hz (N x 1)

    X = fftshift(fft(x));              % Centered spectrum (N x 1)

    figure;
    subplot(2,1,1);
    plot(t, x);
    xlabel('Time (s)');
    ylabel('Amplitude');
    title('Original Audio (Time Domain)');

    subplot(2,1,2);
    plot(f/1000, abs(X));
    xlim([-24 24]);
    xlabel('Frequency (kHz)');
    ylabel('Magnitude');
    title('Original Audio Spectrum');


    %% Steps 2 & 3: Ideal low-pass filter (cutoff = 4 kHz) and sound check
    bw = 4000;                         % Bandwidth limit: 4 kHz

    H_ideal = double(abs(f) <= bw);    % Ideal LPF mask as column vector (N x 1)
    X_filt = X .* H_ideal;             % Element-wise multiplication (both N x 1)

    x_filt = real(ifft(ifftshift(X_filt))); % Recover time-domain filtered signal

    figure;
    subplot(2,1,1);
    plot(t, x_filt);
    xlabel('Time (s)');
    ylabel('Amplitude');
    title('Filtered Audio (Time Domain, BW = 4 kHz)');

    subplot(2,1,2);
    plot(f/1000, abs(X_filt));
    xlim([-24 24]);
    xlabel('Frequency (kHz)');
    ylabel('Magnitude');
    title('Filtered Audio Spectrum (BW = 4 kHz)');

    clear sound;
    sound(x_filt, Fs);                 % Play filtered audio at 48 kHz
    pause(length(x_filt) / Fs + 0.2);


    %% Step 4: Resample to 500 kHz and generate DSB-SC signal
    Fc = 100e3;                         % Carrier frequency: 100 kHz
    Fs_mod = 5 * Fc;                    % Simulation sampling frequency: 500 kHz

    % Resample filtered audio from Fs (48 kHz) to Fs_mod (500 kHz)
    m = resample(x_filt, Fs_mod, Fs);
    m = m(:);                           % Force column vector

    N_mod = length(m);
    t_mod = (0:N_mod-1)' / Fs_mod;      % Time vector at 500 kHz

    % Generate DSB-SC signal: multiply message by carrier (no ammod)
    carrier = cos(2 * pi * Fc * t_mod);
    s_dsbsc = m .* carrier;

    % Compute centered spectrum of DSB-SC signal
    k_mod = (-floor(N_mod/2):(ceil(N_mod/2)-1))';
    f_mod = k_mod * (Fs_mod / N_mod);
    S_dsbsc = fftshift(fft(s_dsbsc));

    figure;
    plot(f_mod/1000, abs(S_dsbsc));
    xlim([-150 150]);                    % Focus around +/-100 kHz carrier
    xlabel('Frequency (kHz)');
    ylabel('Magnitude');
    title('DSB-SC Modulated Signal Spectrum (Fc = 100 kHz, Fs = 500 kHz)');


    %% Steps 5 & 6: Ideal filter for LSB + Coherent detection (no noise)
    % Keep only LSB: |f| in [Fc - bw, Fc], i.e., [96 kHz, 100 kHz] and [-100 kHz, -96 kHz]
    H_lsb_ideal = double((abs(f_mod) >= (Fc - bw)) & (abs(f_mod) <= Fc));
    S_ssb_ideal = S_dsbsc .* H_lsb_ideal;
    s_ssb_ideal = real(ifft(ifftshift(S_ssb_ideal)));

    figure;
    plot(f_mod/1000, abs(S_ssb_ideal));
    xlim([-150 150]);
    xlabel('Frequency (kHz)');
    ylabel('Magnitude');
    title('SSB-SC Spectrum (Ideal Filter - LSB Only)');

    % Coherent demodulation (noiseless): multiply by 2*cos(2*pi*Fc*t) and LPF to 4 kHz
    v_coh_ideal = s_ssb_ideal .* (2 * carrier);
    V_coh_ideal = fftshift(fft(v_coh_ideal));

    H_lpf_mod = double(abs(f_mod) <= bw);
    M_rec_ideal = V_coh_ideal .* H_lpf_mod;
    m_rec_ideal = real(ifft(ifftshift(M_rec_ideal)));

    % Resample back to original Fs (48 kHz) for playback and baseband plots
    x_rec_ideal = resample(m_rec_ideal, Fs, Fs_mod);
    x_rec_ideal = x_rec_ideal(:);

    N_rec = length(x_rec_ideal);
    t_rec = (0:N_rec-1)' / Fs;
    k_rec = (-floor(N_rec/2):(ceil(N_rec/2)-1))';
    f_rec = k_rec * (Fs / N_rec);
    X_rec_ideal = fftshift(fft(x_rec_ideal));

    figure;
    subplot(2,1,1);
    plot(t_rec, x_rec_ideal);
    xlabel('Time (s)');
    ylabel('Amplitude');
    title('Recovered Signal - Ideal Filter (Time Domain)');

    subplot(2,1,2);
    plot(f_rec/1000, abs(X_rec_ideal));
    xlim([-24 24]);
    xlabel('Frequency (kHz)');
    ylabel('Magnitude');
    title('Recovered Signal Spectrum - Ideal Filter');

    clear sound;
    sound(x_rec_ideal, Fs);              % Play recovered audio (ideal filter)
    pause(length(x_rec_ideal) / Fs + 0.2);


    %% Step 7: 4th-order Butterworth filter for LSB + Coherent detection (no noise)
    % Design 4th-order Butterworth bandpass filter for LSB: [96 kHz, 100 kHz]
    Wn_lsb = [(Fc - bw), Fc] / (Fs_mod / 2);
    [b_lsb, a_lsb] = butter(4, Wn_lsb, 'bandpass');

    % Apply Butterworth filter in time domain to isolate LSB
    s_ssb_butt = filter(b_lsb, a_lsb, s_dsbsc);
    S_ssb_butt = fftshift(fft(s_ssb_butt));

    figure;
    plot(f_mod/1000, abs(S_ssb_butt));
    xlim([-150 150]);
    xlabel('Frequency (kHz)');
    ylabel('Magnitude');
    title('SSB-SC Spectrum (4th-Order Butterworth Filter - LSB)');

    % Coherent demodulation (noiseless): multiply by 2*cos(2*pi*Fc*t) and LPF to 4 kHz
    v_coh_butt = s_ssb_butt .* (2 * carrier);

    Wn_lpf = bw / (Fs_mod / 2);
    [b_lpf, a_lpf] = butter(4, Wn_lpf, 'low');
    m_rec_butt = filter(b_lpf, a_lpf, v_coh_butt);

    % Resample back to original Fs (48 kHz) for playback and baseband plots
    x_rec_butt = resample(m_rec_butt, Fs, Fs_mod);
    x_rec_butt = x_rec_butt(:);

    N_rec_b = length(x_rec_butt);
    t_rec_b = (0:N_rec_b-1)' / Fs;
    k_rec_b = (-floor(N_rec_b/2):(ceil(N_rec_b/2)-1))';
    f_rec_b = k_rec_b * (Fs / N_rec_b);
    X_rec_butt = fftshift(fft(x_rec_butt));

    figure;
    subplot(2,1,1);
    plot(t_rec_b, x_rec_butt);
    xlabel('Time (s)');
    ylabel('Amplitude');
    title('Recovered Signal - 4th-Order Butterworth (Time Domain)');

    subplot(2,1,2);
    plot(f_rec_b/1000, abs(X_rec_butt));
    xlim([-24 24]);
    xlabel('Frequency (kHz)');
    ylabel('Magnitude');
    title('Recovered Signal Spectrum - 4th-Order Butterworth');

    clear sound;
    sound(x_rec_butt, Fs);              % Play recovered audio (Butterworth filter)
end

