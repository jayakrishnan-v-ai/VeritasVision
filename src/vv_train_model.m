function model = vv_train_model(X, y, seedBase, cfg)
%VV_TRAIN_MODEL  Module 2. Train the network ensemble on window features.
model.temp = 1; model.unc = []; model.uncAbl = {};
for e=1:cfg.nEnsemble
    net(e) = vv_train_net(X,y,cfg,seedBase+e); %#ok<AGROW>
end
model.net = net;
end
