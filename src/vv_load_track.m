function trk = vv_load_track(file, cfg, dense)
%VV_LOAD_TRACK  Track of a video, with cached features to save time.
%  dense = true also stores every repair window (used by training/evaluation).
if ~exist(cfg.cacheDir,'dir'), mkdir(cfg.cacheDir); end
[~,n] = fileparts(file); c = fullfile(cfg.cacheDir,[n '.mat']);
if exist(c,'file'), s = load(c); trk = s.trk; return; end
vid = vv_read_video(file,cfg); trk = vv_detect_track(vid,cfg);
if dense
    w = unique([vv_windows(trk.T,cfg.baseLen,cfg.baseStride); vv_windows(trk.T,cfg.repairLens,cfg.repairStride)],'rows');
    trk.cache.win = w; trk.cache.F = vv_window_features(trk,w);
    hq = vv_detect_track(vid,cfg,true(1,trk.T),trk.ref);
    hq.cache.win = w; hq.cache.F = vv_window_features(hq,w);
    trk.hq = rmfield(hq,{'M','U','V'});
end
trk = rmfield(trk,{'M','U','V'}); save(c,'trk','-v7');
end
