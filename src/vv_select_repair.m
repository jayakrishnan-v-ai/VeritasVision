function model = vv_select_repair(model, trks, labs, cfg)
%VV_SELECT_REPAIR  Choose the repair settings on the calibration persons.
%  Tries window lengths and light correction, keeps the best mean of frame
%  accuracy and F1. Test persons are never used here.
lens = {16, [16 24], [16 24 32]}; best = -inf;
for i=1:numel(lens)
    for light=[true false]
        c = cfg; c.repairLens = lens{i}; c.repairLight = light; s = 0;
        for k=1:numel(trks)
            r = vv_recognise(trks{k},model,c); u = vv_uncertainty(r,trks{k},model,c);
            m = vv_metrics(getfield(vv_repair(trks{k},r,u.intervals,u.score,model,c),'label'),labs{k}); %#ok<GFLD>
            s = s+(m.acc+m.f1)/2/numel(trks);
        end
        if s>best+1e-9, best = s; model.repairLens = lens{i}; model.repairLight = light; end
    end
end
end
