function model = vv_calibrate(model, trks, labs, cfg)
%VV_CALIBRATE  Module 3. Fit confidence and uncertainty on calibration persons.
%  1. Temperature: makes the confidence match the real accuracy.
%  2. Logistic model: maps the four doubt cues to the chance of a wrong label.
%  trks, labs : tracks and true frame labels of videos not used for training
best = inf; tb = 1;
for tmp = exp(linspace(log(0.5),log(4),25))
    model.temp = tmp; L = 0; n = 0;
    for i=1:numel(trks)
        r = vv_recognise(trks{i},model,cfg); y = labs{i};
        p = r.Pf(sub2ind(size(r.Pf),1:numel(y),y)); L = L-sum(log(p+1e-6)); n = n+numel(y);
    end
    if L/n<best, best = L/n; tb = tmp; end
end
model.temp = tb; model.unc = [];
C = zeros(0,4); e = zeros(0,1);
for i=1:numel(trks)
    r = vv_recognise(trks{i},model,cfg); u = vv_uncertainty(r,trks{i},model,cfg);
    C = [C; u.cues]; e = [e; double(r.label(:)~=labs{i}(:))]; %#ok<AGROW>
end
model.unc = logit(C,e);
% weights for the ablation study: confidence only, and one cue removed
sets = {1, [2 3 4], [1 3 4], [1 2 4], [1 2 3]}; model.uncAbl = cell(1,numel(sets));
for s=1:numel(sets)
    w = zeros(5,1); w([1 1+sets{s}]) = logit(C(:,sets{s}),e); model.uncAbl{s} = w;
end
end

function w = logit(C,e)
% ridge logistic regression, Newton steps
X = [ones(size(C,1),1) C]; w = zeros(size(X,2),1); R = 1*eye(numel(w)); R(1)=0;
for it=1:30
    p = 1./(1+exp(-X*w)); g = X'*(p-e)+R*w; H = X'*bsxfun(@times,X,p.*(1-p))+R+1e-6*eye(numel(w));
    d = H\g; w = w-d; if norm(d)<1e-6, break; end
end
end
