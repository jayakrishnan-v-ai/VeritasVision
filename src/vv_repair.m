function rep = vv_repair(trk, rec, intervals, score, model, cfg, vid)
%VV_REPAIR  Module 4. Adaptive temporal evidence repair within a budget.
%  Unreliable intervals are taken in order of score. Each is examined again
%  with dense windows of several lengths. If the dense stride does not fit in
%  the remaining budget a coarser stride is tried, otherwise it is skipped.
%  The frames of these windows are processed again with light correction, so the
%  second look uses new evidence and not only the first-pass motion maps.
%  Frames outside the repaired intervals keep their first-pass result.
T = trk.T; full = vv_windows(T,cfg.repairLens,cfg.repairStride);
rep.fullCost = sum(diff(full,1,2)+1);
left = cfg.budget*rep.fullCost; rep.cost = 0;
Pf = rec.Pf; rep.done = zeros(0,3); used = false(size(full,1),1); mask = false(T,1);
c = mean(full,2);
[~,ord] = sort(score,'descend');
for i=ord(:)'
    for st=[1 2 4]
        in = c>=intervals(i,1)-2 & c<=intervals(i,2)+2 & ~used & mod(full(:,1)-1,cfg.repairStride*st)==0;
        cost = sum(diff(full(in,:),1,2)+1);
        if any(in) && cost<=left
            used = used|in; left = left-cost; rep.cost = rep.cost+cost;
            mask(intervals(i,1):intervals(i,2)) = true;
            rep.done(end+1,:) = [intervals(i,:) cfg.repairStride*st]; break;
        end
    end
end
if any(used)
    win = full(used,:);
    if ~cfg.repairLight, hq = trk;                    % ablation: no new evidence
    elseif isfield(trk,'hq'), hq = trk.hq;            % cached by training/evaluation
    else
        need = false(1,T);
        for j=1:size(win,1), need(max(1,win(j,1)-6):min(T,win(j,2)+6)) = true; end
        hq = vv_detect_track(vid,cfg,need,trk.ref);
    end
    [P,dis] = vv_predict(model,vv_get_features(hq,win));
    % weight of a window: how well the person was seen, and how decided it is
    w = zeros(size(win,1),1);
    for j=1:numel(w), w(j) = 0.05+mean(hq.vis(win(j,1):win(j,2))); end
    w = w.*max(P,[],2).^2;
    [Pn,~,ws] = vv_fuse_windows(win,P,dis,T,w);
    m = mask & ws>0; Pf(m,:) = 0.8*Pn(m,:)+0.2*rec.Pf(m,:);
end
rep.Pf = Pf; rep.mask = mask;
rep.label = vv_smooth_labels(Pf,cfg.minEvent);
rep.conf  = Pf(sub2ind(size(Pf),1:T,rep.label));
rep.events = vv_labels_to_events(rep.label,rep.conf);
end
