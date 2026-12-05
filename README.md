# Analog Communications MATLAB assignment

Fall 2026 project skeleton for the DSB, SSB, and FM experiments. Each person has a separate MATLAB entry point and report draft so all six can work in parallel.

## Run a starter

1. Save the assignment audio as `data/assignment_audio.wav`, or keep its original filename and pass its path to your entry point. See [audio setup](data/README.md).
2. Open MATLAB in the repository root and add the MATLAB folder to the path.
3. Call the entry point listed below for your part. For example:

```matlab
addpath('matlab')
caroline_dsb_envelope
% To use an audio file with a different name or format:
caroline_dsb_envelope(fullfile('data', 'course-audio.mp3'))
```

The shared setup loads the audio as mono, verifies its 48 kHz sampling rate, and provides the 4 kHz cutoff, 100 kHz carrier, and 500 kHz simulation rate. Implement each experiment from that same input. The starter currently loads the audio and marks the experiment steps to implement.

## Work division

| Owner | Scope | MATLAB | Report draft |
| --- | --- | --- | --- |
| Caroline | DSB transmission and envelope detection | [caroline_dsb_envelope.m](matlab/caroline_dsb_envelope.m) | [Caroline](report/sections/caroline.md) |
| David | DSB coherent detection | [david_dsb_coherent.m](matlab/david_dsb_coherent.m) | [David](report/sections/david.md) |
| Ibrahim | SSB ideal and Butterworth filters | [ibrahim_ssb_filters.m](matlab/ibrahim_ssb_filters.m) | [Ibrahim](report/sections/ibrahim.md) |
| Mohamed | SSB noise and envelope detection | [mohamed_ssb_reception.m](matlab/mohamed_ssb_reception.m) | [Mohamed](report/sections/mohamed.md) |
| Omar | Narrowband FM and final assembly | [omar_narrowband_fm.m](matlab/omar_narrowband_fm.m) | [Omar](report/sections/omar.md) |
| Rokaia | Wideband FM and FM comparison | [rokaia_wideband_fm.m](matlab/rokaia_wideband_fm.m) | [Rokaia](report/sections/rokaia.md) |

Work in your MATLAB file and report draft. Export labeled plots to `report/figures/<your-name>/`. Keep paths relative and verify that your entry point runs with the original audio.

## Final handoff

Each member completes their commented MATLAB code, labeled plots, and report draft with results and personal conclusions. Omar combines the drafts into one report and packages it with the MATLAB files and shared setup in a `.rar` archive. See [report assembly](report/README.md).
