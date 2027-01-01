function train_models()
%TRAIN_MODELS  Train and calibrate all models (about 10 minutes on a laptop CPU).
%  Leave-one-person-out: for every test person, six persons are used for
%  training and two for calibration. A model never sees its test person.
%  Fold 10 is for your own videos: trained on persons 1-7, calibrated on 8-9.
vv_setup(); cfg = vv_config(); nP = numel(cfg.persons);
fprintf('Step 1/3  Features of the 90 training clips\n');
X = []; y = []; p = [];
for k=1:cfg.nClass
    for q=1:nP
        f = fullfile(cfg.clipDir,cfg.classes{k},[cfg.persons{q} '_' cfg.classes{k} '.avi']);
        trk = vv_detect_track(vv_read_video(f,cfg),cfg);
        w = vv_windows(trk.T,cfg.trainLens,cfg.trainStride);
        [a,b] = vv_window_features(trk,w); n = size(w,1);
        X = [X;a;b]; y = [y;k*ones(2*n,1)]; p = [p;q*ones(2*n,1)]; %#ok<AGROW>
    end
    fprintf('  %s done\n',cfg.classes{k});
end
fprintf('Step 2/3  Features of the 27 long videos\n');
trks = cell(nP,3); labs = trks;
for q=1:nP
    for n=1:3
        name = sprintf('%s_%02d',cfg.persons{q},n);
        trks{q,n} = vv_load_track(fullfile(cfg.longDir,[name '.avi']),cfg,true);
        labs{q,n} = vv_ground_truth(name,trks{q,n}.T,cfg);
    end
end
fprintf('Step 3/3  Training\n');
for f=1:nP+1
    if f<=nP, cal = [mod(f,nP)+1, mod(f+1,nP)+1]; test = f; else, cal = [8 9]; test = 0; end
    tr = ~ismember(p,[cal test]);
    m = vv_train_model(X(tr,:),y(tr),cfg.seed*100+f*10,cfg);
    a = trks(cal,:); b = labs(cal,:);
    m = vv_calibrate(m,a(:),b(:),cfg); m = vv_select_repair(m,a(:),b(:),cfg); m.testPerson = test; m.calPersons = cal;
    models(f) = m; %#ok<AGROW>
    fprintf('  model %2d ready (temperature %.2f, repair windows %s, light correction %d)\n',f,m.temp,mat2str(m.repairLens),m.repairLight);
end
classes = cfg.classes; %#ok<NASGU>
save(cfg.modelFile,'models','classes','-v7');
fprintf('Saved: %s\n',cfg.modelFile);
end
