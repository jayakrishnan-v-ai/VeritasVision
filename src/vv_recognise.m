function rec = vv_recognise(trk, model, cfg)
%VV_RECOGNISE  Module 2. First pass: label, start, end and confidence.
%  Uses few, short windows, so it is cheap. rec.cost counts processed frames.
win = vv_windows(trk.T,cfg.baseLen,cfg.baseStride);
[P,dis] = vv_predict(model,vv_get_features(trk,win));
[Pf,df] = vv_fuse_windows(win,P,dis,trk.T);
rec.win = win; rec.P = P; rec.dis = dis; rec.Pf = Pf; rec.df = df;
rec.label = vv_smooth_labels(Pf,cfg.minEvent);
rec.conf  = Pf(sub2ind(size(Pf),1:trk.T,rec.label));
rec.events = vv_labels_to_events(rec.label,rec.conf);
rec.cost = sum(diff(win,1,2)+1);
end
