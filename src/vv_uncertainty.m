function unc = vv_uncertainty(rec, trk, model, cfg, k)
%VV_UNCERTAINTY  Module 3. Estimate how likely each frame label is wrong.
%  Cues (T x 4): 1 low calibrated confidence, 2 disagreement of the ensemble
%  and of neighbouring windows over time, 3 tracking break nearby, 4 lost view.
%  A logistic model fitted on the calibration persons joins the cues into u.
T = trk.T; C = zeros(T,4);
C(:,1) = 1-rec.conf(:);
% temporal disagreement: distance between neighbouring window predictions
P = rec.P; n = size(P,1); td = zeros(T,1); cnt = td;
for i=1:n-1
    r = round(mean(rec.win(i,:))):round(mean(rec.win(i+1,:)));
    td(r) = td(r)+0.5*sum(abs(P(i,:)-P(i+1,:))); cnt(r) = cnt(r)+1;
end
td = td./max(cnt,1);
C(:,2) = 0.5*min(1,3*rec.df(:))+0.5*td;
b = find(trk.brk); near = zeros(T,1);
for i=1:numel(b), near = max(near,exp(-((1:T)'-b(i)).^2/(2*6^2))); end
C(:,3) = near;
C(:,4) = 1-trk.vis(:);
unc.cues = C;
% k selects ablation weights: 1 confidence only, 2..5 one cue removed
unc.u = zeros(T,1); unc.intervals = zeros(0,2); unc.score = [];
if isempty(model.unc), return; end
if nargin<5, w = model.unc; else, w = model.uncAbl{k}; end
Z = [ones(T,1) C]*w(:);
unc.u = conv(1./(1+exp(-Z)),ones(5,1)/5,'same');
% ---- intervals: runs above the threshold, padded and merged
bad = unc.u>cfg.uncThr; bad = conv(double(bad),ones(2*cfg.repairPad+1,1),'same')>0;
d = diff([0;bad;0]); s = find(d==1); e = find(d==-1)-1;
unc.intervals = [s e];
unc.score = arrayfun(@(i) mean(unc.u(s(i):e(i))),(1:numel(s))');
end
