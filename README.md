# Analog Communications MATLAB Lab

Fall 2026 coursework covering double-sideband (DSB), single-sideband (SSB), and frequency modulation (FM). Each experiment has a MATLAB entry point that loads the same course recording.

## Quick start

1. Install MATLAB with Signal Processing Toolbox. The DSB coherent-detection experiment was verified in MATLAB R2025b.
2. Create `data/` in the repository root and save the original 48 kHz recording as `data/assignment_audio.wav`. [Download the course recording](https://drive.google.com/file/d/1aRAyA5CEExaQr3cNCMBnC4Uw08dOHrDX/view).
3. Open MATLAB in the repository root and call the experiment you want to run.

```matlab
addpath('matlab')
david_dsb_coherent
```

Pass the audio path as the first argument if you keep the original filename or store the recording elsewhere. Git ignores the local audio files in `data/`.

The shared setup loads the recording as mono and checks the 48 kHz sample rate. The assignment uses a 4 kHz baseband cutoff, a 100 kHz carrier, and a 500 kHz simulation rate. [Shared setup](matlab/assignment_setup.m)

## Experiments

| Experiment | Scope | Owner | MATLAB entry point |
| --- | --- | --- | --- |
| 1, steps 1–7 | DSB transmission and envelope detection | Caroline | [caroline_dsb_envelope](matlab/caroline_dsb_envelope.m) |
| 1, steps 8–10 | DSB coherent detection with noise and oscillator mismatch | David | [david_dsb_coherent](matlab/david_dsb_coherent.m) |
| 2, steps 1–7 | SSB with ideal and Butterworth filters | Ibrahim | [ibrahim_ssb_filters](matlab/ibrahim_ssb_filters.m) |
| 2, steps 8–9 | SSB reception with noise and envelope detection | Mohamed | [mohamed_ssb_reception](matlab/mohamed_ssb_reception.m) |
| 3, steps 1–4 | Narrowband FM and final assembly | Omar | [omar_narrowband_fm](matlab/omar_narrowband_fm.m) |
| 3, steps 1–4 | Wideband FM and comparison with narrowband FM | Rokaia | [rokaia_wideband_fm](matlab/rokaia_wideband_fm.m) |

The DSB entry points ran on the original recording. SSB still needs filter-order, receiver-parameter, and playback checks.

See [Rokaia’s wideband FM report](report/sections/rokaia.md) for the measured bandwidth, recovery results, and figures.

## Reproduce the DSB coherent-detection plots

From the repository root in MATLAB, this call saves four PNGs and returns the measured SNR and recovery error for each case. Set `PlayAudio` to `true` to play the nine noisy outputs at 48 kHz.

```matlab
addpath('matlab')
results = david_dsb_coherent(PlayAudio=false, ...
    OutputDirectory=fullfile('report', 'figures', 'david'));
```

The run covers synchronized detection, a +100 Hz oscillator offset, and a +20° phase error. Each setting runs at 0, 10, and 30 dB input SNR and with a noiseless control.

## Final submission

Each contributor supplies their commented MATLAB file, labeled waveform and spectrum plots, measured results, and conclusions. Omar assembles the report in experiment order, adds the MATLAB listings in a shared appendix, and packages the report with the six `.m` files and `assignment_setup.m` in a `.rar` archive.
