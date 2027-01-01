function lab = vv_smooth_labels(Pf, minLen)
%VV_SMOOTH_LABELS  Frame labels without events shorter than minLen frames.
%  The shortest event is given to the neighbour with more support, repeatedly.
[~,lab] = max(Pf,[],2); lab = lab';
while true
    ev = vv_labels_to_events(lab,ones(size(lab)));
    if numel(ev)<2, break; end
    len = [ev.b]-[ev.a]+1; [m,i] = min(len);
    if m>=minLen, break; end
    r = ev(i).a:ev(i).b; best = -inf; k = ev(i).label;
    for j=[i-1 i+1]
        if j>=1 && j<=numel(ev)
            s = sum(Pf(r,ev(j).label))+1e-3*len(j)/numel(lab);
            if s>best, best = s; k = ev(j).label; end
        end
    end
    lab(r) = k;
end
end
