function m = vv_metrics(lab, gt)
%VV_METRICS  Frame accuracy, segmental edit score and F1 at IoU 0.5 (percent).
m.acc = 100*mean(lab(:)==gt(:));
p = vv_labels_to_events(lab,ones(size(lab))); g = vv_labels_to_events(gt,ones(size(gt)));
a = [p.label]; b = [g.label]; D = zeros(numel(a)+1,numel(b)+1); D(:,1) = 0:numel(a); D(1,:) = 0:numel(b);
for i=1:numel(a), for j=1:numel(b)
    D(i+1,j+1) = min([D(i,j+1)+1, D(i+1,j)+1, D(i,j)+(a(i)~=b(j))]);
end, end
m.edit = 100*(1-D(end,end)/max(numel(a),numel(b)));
used = false(1,numel(g)); tp = 0;
for i=1:numel(p)
    iou = zeros(1,numel(g));
    for j=find(b==a(i) & ~used)
        in = min(p(i).b,g(j).b)-max(p(i).a,g(j).a)+1; un = max(p(i).b,g(j).b)-min(p(i).a,g(j).a)+1;
        iou(j) = max(0,in/un);
    end
    [q,j] = max(iou); if q>=0.5, tp = tp+1; used(j) = true; end
end
m.f1 = 100*2*tp/(numel(p)+numel(g));
end
