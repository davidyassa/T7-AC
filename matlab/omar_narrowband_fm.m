function result = omar_narrowband_fm(varargin)
%OMAR_NARROWBAND_FM Experiment 3 narrowband path and AM comparison.
% Use PlayAudio=false for unattended runs. The result contains stage samples.
    result = fm_lab("narrowband", varargin{:});
end
