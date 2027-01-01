function cfg = vv_config()
%VV_CONFIG  All settings of the VeritasVision project in one place.
root = fileparts(fileparts(mfilename('fullpath')));
cfg.root       = root;
cfg.clipDir    = fullfile(root,'dataset','clips');
cfg.longDir    = fullfile(root,'dataset','long_videos');
cfg.modelFile  = fullfile(root,'models','vv_models.mat');
cfg.cacheDir   = fullfile(root,'models','cache');
cfg.resultDir  = fullfile(root,'results');

% ---- Activities (Weizmann dataset folder names) and readable names
cfg.classes = {'bend','jack','jump','pjump','run','side','skip','walk','wave1','wave2'};
cfg.names   = {'bending','doing jumping jacks','jumping forward','jumping in place', ...
               'running','galloping sideways','skipping','walking', ...
               'waving one hand','waving two hands'};
cfg.persons = {'daria','denis','eli','ido','ira','lena','lyova','moshe','shahar'};
cfg.nClass  = numel(cfg.classes);

% ---- Module 1: pre-processing
cfg.height     = 144;     % frame height used by the pipeline (pixels)
cfg.motionThr  = 10;      % grey-level change that counts as motion
cfg.breakRatio = 3.5;     % jump in whole-frame change that marks a tracking break

% ---- Module 2: activity recognition
cfg.baseLen    = 16;      % first pass: window length (frames)
cfg.baseStride = 8;       % first pass: window stride (frames)
cfg.trainLens  = [16 24 32];
cfg.trainStride= 4;
cfg.hidden     = 64;      % hidden units
cfg.nEnsemble  = 5;       % ensemble members
cfg.epochs     = 40;
cfg.batch      = 128;
cfg.lr         = 2e-3;
cfg.weightDecay= 1e-3;
cfg.dropout    = 0.4;
cfg.minEvent   = 8;       % shortest event kept (frames)

% ---- Module 3 and 4: uncertainty and repair
cfg.repairLens   = [16 24 32];
cfg.repairStride = 2;
cfg.repairLight  = true;  % repair re-processes doubtful frames with light correction
cfg.budget       = 0.30;  % fraction of the cost of re-checking the full video
cfg.uncThr       = 0.30;  % estimated error probability that marks a frame unreliable
cfg.repairPad    = 4;     % frames added on both sides of an unreliable interval

% ---- Module 7: claims
cfg.boundaryTol  = 3;     % boundary change (frames) that is not treated as a revision
cfg.claimIoU     = 0.5;   % overlap needed for a time claim to be correct
cfg.seed         = 7;
end
