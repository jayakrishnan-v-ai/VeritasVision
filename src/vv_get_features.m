function F = vv_get_features(trk, win)
%VV_GET_FEATURES  Window features, taken from the cache when it is available.
if isfield(trk,'cache') && ~isempty(trk.cache)
    [ok,loc] = ismember(win,trk.cache.win,'rows');
    if all(ok), F = trk.cache.F(loc,:); return; end
end
F = vv_window_features(trk,win);
end
