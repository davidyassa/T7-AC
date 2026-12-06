# Wideband FM and FM comparison

**Owner** Rokaia  
**Scope** Experiment 3, steps 1–4 (wideband FM)

## Method

- [:heavy_check_mark:] Prepare the filtered audio. Choose and justify a wideband FM setting and plot the modulated spectrum.
- [:heavy_check_mark:] Recover the message without noise using differentiation and envelope detection. Plot the recovered waveform.
- [:heavy_check_mark:] Compare narrowband and wideband modulation conditions and occupied bandwidth in your report section.

## Results

### 1. Filtered audio

![Original spectrum, filtered spectrum and filtered waveform](../figures/rokaia/wbfm_Filtered_Audio.png)

*Figure 1: Original audio spectrum, spectrum after the ideal 4 kHz lowpass filter, and the filtered waveform.*

The original spectrum extends beyond 4 kHz. After filtering, only content up to 4 kHz remains, so the message is band-limited to W = 4 kHz.

### 2. Wideband FM spectrum and waveform (β = 5)

![WBFM spectrum and waveform](../figures/rokaia/wbfm_Wideband_FM.png)

*Figure 2: WBFM spectrum around the 100 kHz carrier (top) and a zoomed view of the waveform (bottom).*

β = 5, so Δf = βW = 20 kHz. 
Carson's rule gives 2(β+1)W = 48 kHz. 
The measured 99% power bandwidth is **24.8 kHz**.

### 3. Effect of β on bandwidth

![Beta sweep](../figures/rokaia/wbfm_Beta_Sweep.png)

*Figure 3: Spectra for β = 0.1, 1, 5 and 10.*

| β | Measured 99.9% BW (kHz) | Carson's rule (kHz) |
|---|---|---|
| 0.1 | 3.0 | 8.8 |
| 1 | 10.2 | 16 |
| 5 | 36.8 | 48 |
| 10 | 71.1 | 88 |

### 4. Recovered message

![Original vs recovered message](../figures/rokaia/wbfm_Recovered_Message.png)

*Figure 4: Original filtered message (top) and message recovered by the differentiator and envelope detector (bottom).*

Recovery MSE: **6.8 × 10⁻¹⁰**. The recovered waveform matches the original. The differentiator turns the frequency variation into an amplitude variation, and the envelope detector extracts it.

## Personal conclusions

- **Wideband condition:** FM is wideband when β = Δf/W ≫ 1. We used β = 5 (Δf = 20 kHz, W = 4 kHz), and the spectrum shows a carrier with many sideband pairs, unlike NBFM, which has one pair like AM.
- **Bandwidth:** the measured 99.9% power bandwidth for β = 5 was 36.8 kHz, below Carson's 48 kHz because real audio rarely reaches peak deviation. It grows roughly in proportion to β (10.2, 36.8 and 71.1 kHz for β = 1, 5 and 10).
- **Narrowband case:** at β = 0.1 almost all the power is in the carrier, so the measured bandwidth (3.0 kHz) is far below the theoretical 2W = 8 kHz.
- **Trade-off:** WBFM uses far more bandwidth than AM (about 8 kHz) in exchange for better noise immunity.
- **Demodulation:** the differentiator and envelope detector recovered the message almost perfectly (MSE ≈ 6.8 × 10⁻¹⁰, no noise).

## MATLAB code

```matlab
function rokaia_wideband_fm(varargin)
    pkg load signal
% Rokaia | Wideband FM and FM comparison
% Call with no arguments for the default audio, or pass a local audio path.

    [message, settings] = assignment_setup(varargin{:});
    fprintf('Loaded %d samples at %g kHz.\n', ...
        numel(message), settings.audioSampleRate / 1000);

    Fa = settings.audioSampleRate;
    W = settings.basebandCutoffHz;
    Fc = settings.carrierHz;
    Fs = settings.simulationSampleRate;
    beta = 5; % wideband index
 % preparing filtered audio LPF @ 4khz
    N=numel(message);
    f=((0:N-1)-floor(N/2))'*(Fa/N); % axis for fftshift
    M = fftshift(fft(message));
    MF=M.*(abs(f)<=W); %ideal low pass filter
    fn =real(ifft(ifftshift(MF))); %filtered msg
    figure('Name','Filtered Audio');
    subplot(3,1,1);
    plot(f/1e3,abs(M)/N);
    xlim([-24 24]);
    xlabel('Frequency (kHz)');
    ylabel('Magnitude');
    title('Original Audio Spectrum');
    subplot(3,1,2);
    plot(f/1e3,abs(MF)/N);
    xlim([-24 24]);
    xlabel('Frequency (kHz)');
    ylabel('Magnitude');
    title('Filtered Audio Spectrum');
    subplot(3,1,3);
    plot((0:N-1)/Fa,fn);
    xlabel('Time (s)');
    ylabel('Amplitude');
    title('Filtered Audio Waveform');
    disp("playing audio");
    play_audio(fn,Fa,'filtered.wav');
    %% wideband FM
    [p,q]=rat(Fs/Fa); %500k/48k
    mn=resample(fn,p,q); %resample to 500k
    mn = mn/max(abs(mn)); %normalize
    t = (0:numel(mn)-1)'/Fs; %time axis
    s = fm_modulate(mn,beta,W,Fc,Fs); %wideband FM

    [fa,S] = spectrum_of(s,Fs);
    figure('Name','Wideband FM');
    subplot(2,1,1);
    plot(fa/1e3,abs(S));
    xlim([-150 150]);
    xlabel('Frequency (kHz)');
    ylabel('Magnitude');
    title('Wideband FM Spectrum');
    subplot(2,1,2);
    plot(t,s);
    xlim([0.5 0.502]); %zoom to see the carrier
    xlabel('Time (s)');
    ylabel('Amplitude');
    title('Wideband FM Waveform');


    %get occupied bandwidth and compare with carson's
    Bw_occ = occupied_bw(fa,S,0.99)/1e3;
    Bw_Cars = 2*(beta+1)*W/1e3;
    disp(['Occupied Bandwidth: ',num2str(Bw_occ),' kHz']);
    disp(['Carson''s Bandwidth: ',num2str(Bw_Cars),' kHz']);

    % beta sweep 
    betas=[0.1 1 5 10];
    bw_meas = zeros(size(betas)); % measured bandwidth for each beta
    figure('Name','Beta Sweep');
    for i =1:numel(betas)
        beta = betas(i);
        s = fm_modulate(mn,beta,W,Fc,Fs); %wideband FM
        [fa,S] = spectrum_of(s,Fs);
        subplot(numel(betas),1,i);
        plot(fa/1e3,abs(S));
        xlim([-150 150]);
        xlabel('Frequency (kHz)');
        ylabel('Magnitude');
        title(['Wideband FM Spectrum for Beta = ',num2str(beta)]);
        bw_meas(i) = occupied_bw(fa,S,0.99)/1e3;
        fprintf('beta = %g, occupied BW = %.1f kHz, Carson = %.1f kHz\n', ...
            beta, bw_meas(i), 2*(beta+1)*W/1e3);
    end

    % summary for the NBFM vs WBFM comparison 
    disp('NBFM vs WBFM summary');
    disp(['NBFM (beta = 0.1): occupied BW = ',num2str(bw_meas(1)),' kHz (about 2W = ',num2str(2*W/1e3),' kHz)']);
    disp(['WBFM (beta = 5):   occupied BW = ',num2str(bw_meas(3)),' kHz (Carson = ',num2str(Bw_Cars),' kHz)']);

    %% demodulation: differentiator + envelope detector (no noise)
    beta = 5; % go back to the wideband index
    kf = beta*W;
    s = fm_modulate(mn,beta,W,Fc,Fs);
    d = [0; diff(s)]*Fs; % differentiator
    env = abs(hilbert(d)); % envelope detector
    % a sampled diff has gain 2*Fs*sin(pi*fi/Fs), so invert it to get fi
    fi = (Fs/pi)*asin(min(env/(2*Fs),1));
    m_hat = (fi - Fc)/kf; % remove carrier and scale

    idx = 2000:numel(m_hat)-2000; % skip edge effects
    mse = mean((mn(idx) - m_hat(idx)).^2);
    fprintf('Recovery MSE = %.3e\n', mse);

    k = idx(1):idx(1)+round(0.05*Fs); % 50 ms zoom
    figure('Name','Recovered Message');
    subplot(2,1,1);
    plot(t(k),mn(k));
    xlabel('Time (s)');
    ylabel('Amplitude');
    title('Original Filtered Message');
    subplot(2,1,2);
    plot(t(k),m_hat(k));
    xlabel('Time (s)');
    ylabel('Amplitude');
    title('Recovered Message (WBFM)');

    m_out = resample(m_hat,q,p); % back to 48k
    disp("playing recovered audio");
    play_audio(m_out,Fa,'recovered.wav');
    save_figures('../data');
end
function s = fm_modulate(m,beta,W,Fc,Fs)
    kf = beta*W; % frequency deviation
    t = (0:numel(m)-1)'/Fs; % time axis
    s = cos(2*pi*Fc*t + 2*pi*kf*cumsum(m)/Fs); % wideband FM signal
end
function bw = occupied_bw(f,S,threshold)
    % Occupied bandwidth of the positive-frequency spectrum.
    % threshold is the fraction of power to keep (e.g., 0.99 for 99%).
    pos = f > 0;
    fp = f(pos);
    power = abs(S(pos)).^2;
    cumulative_power = cumsum(power)/sum(power);
    lo = fp(find(cumulative_power >= (1-threshold)/2,1));
    hi = fp(find(cumulative_power >= (1+threshold)/2,1));
    bw = hi - lo;
end
function [fa,S] = spectrum_of(s,Fs)
    N = numel(s);
    f = ((0:N-1)-floor(N/2))'*(Fs/N); % frequency axis
    S = fftshift(fft(s));
    fa = f;
end
function play_audio(x,Fa,fname)
    x=x(:)/max(abs(x)); % normalize
    audiowrite(fname,x,Fa);
    try
        soundsc(x,Fa);
        pause(numel(x)/Fa + 0.5);
    catch
        disp('Audio playback not supported on this platform.');
    end
end

function save_figures(outDir)
    if ~isfolder(outDir)
        mkdir(outDir);
    end
    figs = findall(0,'type','figure');
    for i = 1:numel(figs)
        name=get(figs(i),'Name');
        if isempty(name)
            name = ['figure',num2str(i)];
        end
        name=strrep(name,'/','_');
        print(figs(i),fullfile(outDir,['wbfm_',name,'.png']),'-dpng','-r150');
    end
    disp(['Saved ',num2str(numel(figs)),' figures to ',outDir]);
end
```