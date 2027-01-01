function ev = vv_labels_to_events(lab, conf)
%VV_LABELS_TO_EVENTS  Join equal neighbouring frame labels into events.
%  ev(i): label, a (first frame), b (last frame), conf (mean confidence)
cut = [0 find(diff(lab)~=0) numel(lab)];
ev = struct('label',{},'a',{},'b',{},'conf',{});
for i=1:numel(cut)-1
    r = cut(i)+1:cut(i+1);
    ev(i) = struct('label',lab(r(1)),'a',r(1),'b',r(end),'conf',mean(conf(r)));
end
end
