function R = vv_evaluate(log)
%VV_EVALUATE  Module 8. Full evaluation on the 27 long videos.
%  Every video is tested with the model that never saw that person.
%  Compares repair strategies, budgets, doubt cues and claim checking.
%  Results are written to the results folder as CSV files and figures.
if nargin<1, log = @(s) fprintf('%s\n',s); end
cfg0 = vv_config(); cfg = cfg0; S = load(cfg.modelFile); Q = vv_read_csv(fullfile(cfg.longDir,'questions.csv'));
if ~exist(cfg.resultDir,'dir'), mkdir(cfg.resultDir); end
D = vv_read_csv(fullfile(cfg.longDir,'degraded.csv'));
meth = {'First pass only','Random intervals','Confidence only','Proposed repair','Full re-check'};
bud = [0 .05 .1 .2 .3 .4 .5 1];
abl = {'Full proposed method','Without confidence','Without disagreement','Without tracking break','Without lost view', ...
       'No light correction in repair','Light correction always on','Repair windows not selected (16 24 32)'};
nV = numel(cfg.persons)*3;
M = nan(nV,5,3); cost = zeros(nV,5); B = nan(nV,numel(bud),2); AB = nan(nV,numel(abl),3);
Cm1 = zeros(cfg.nClass); Cm2 = Cm1; cf = []; ok = []; cfU = []; uu = []; er = [];
deg = zeros(3,3); clm = zeros(3,6); nAns = 0; right = zeros(1,2); v = 0; sec = zeros(1,2);
for p=1:numel(cfg.persons)
    model = S.models(p); cfg = vv_model_config(cfg0,model); raw = model; raw.temp = 1;
    for n=1:3
        v = v+1; name = sprintf('%s_%02d',cfg.persons{p},n); log(['Evaluating ' name]);
        trk = vv_load_track(fullfile(cfg.longDir,[name '.avi']),cfg,true);
        gt = vv_ground_truth(name,trk.T,cfg); T = trk.T;
        tic; rec = vv_recognise(trk,model,cfg); sec(1) = sec(1)+toc;
        unc = vv_uncertainty(rec,trk,model,cfg);
        rep = cell(1,5); rep{1} = rec; rep{1}.cost = 0;
        rand('state',1000+v); %#ok<RAND>
        a = (1:24:T)'; iv = [a min(T,a+23)]; iv = iv(randperm(numel(a)),:);
        rep{2} = vv_repair(trk,rec,iv,(numel(a):-1:1)',model,cfg);
        uc = vv_uncertainty(rec,trk,model,cfg,1);
        rep{3} = vv_repair(trk,rec,uc.intervals,uc.score,model,cfg);
        tic; rep{4} = vv_repair(trk,rec,unc.intervals,unc.score,model,cfg); sec(2) = sec(2)+toc;
        c1 = cfg; c1.budget = 1; rep{5} = vv_repair(trk,rec,[1 T],1,model,c1);
        for k=1:5
            m = vv_metrics(rep{k}.label,gt); M(v,k,:) = [m.acc m.edit m.f1]; cost(v,k) = 100*rep{k}.cost/rep{5}.fullCost;
        end
        for k=1:numel(bud)
            c1.budget = bud(k); m = vv_metrics(getfield(vv_repair(trk,rec,unc.intervals,unc.score,model,c1),'label'),gt); B(v,k,1) = m.f1; %#ok<GFLD>
            m = vv_metrics(getfield(vv_repair(trk,rec,iv,(numel(a):-1:1)',model,c1),'label'),gt); B(v,k,2) = m.f1; %#ok<GFLD>
        end
        % ---- ablation
        for k=1:numel(abl)
            c2 = cfg; un = unc;
            if k>=2 && k<=5, un = vv_uncertainty(rec,trk,model,cfg,k); end
            if k==6 || k==7, c2.repairLight = k==7; end
            if k==8, c2.repairLens = cfg0.repairLens; end
            r = vv_repair(trk,rec,un.intervals,un.score,model,c2); m = vv_metrics(r.label,gt); AB(v,k,:) = [m.acc m.edit m.f1];
        end
        % ---- confusion, calibration, doubt quality, degraded parts
        Cm1 = Cm1+accumarray([gt(:) rec.label(:)],1,[1 1]*cfg.nClass); Cm2 = Cm2+accumarray([gt(:) rep{4}.label(:)],1,[1 1]*cfg.nClass);
        r0 = vv_recognise(trk,raw,cfg); cfU = [cfU; r0.conf(:)]; cf = [cf; rec.conf(:)]; ok = [ok; rec.label(:)==gt(:)]; %#ok<AGROW>
        uu = [uu; unc.u]; er = [er; rec.label(:)~=gt(:)]; %#ok<AGROW>
        reg = 3*ones(1,T); d = find(strcmp(D(:,1),name));
        for i=d(:)', reg(str2double(D{i,2}):str2double(D{i,3})) = 1+strcmp(D{i,4},'low light'); end
        for i=1:3
            in = reg==i; deg(i,:) = deg(i,:)+[sum(in) sum(rec.label(in)==gt(in)) sum(rep{4}.label(in)==gt(in))];
        end
        % ---- questions and claims
        mem = vv_memory_init(rec.events); ans0 = {}; gtEv = vv_labels_to_events(gt,ones(1,T));
        for i=find(strcmp(Q(:,1),name))', ans0{end+1} = vv_agentic_rag(Q{i,2},rec.events,trk.fps,cfg); end %#ok<AGROW>
        mem = vv_memory_revise(mem,rep{4}.events,cfg); act = vv_memory_active(mem);
        modes = {'none','all','interval'};
        for k=1:3
            tic; [an,st] = vv_revalidate(ans0,mem,trk.fps,cfg,modes{k}); t = toc;
            stale = 0; good = 0; tot = 0;
            for i=1:numel(an), for c=an{i}.claims
                stale = stale+~vv_verify_claim(c,act,cfg); good = good+vv_verify_claim(c,gtEv,cfg); tot = tot+1;
            end, end
            clm(k,:) = clm(k,:)+[tot st.checked stale good t st.revised];
            if k~=2
                for i=1:numel(an)
                    g = true; for c=an{i}.claims, g = g && vv_verify_claim(c,gtEv,cfg); end
                    right(1+(k==3)) = right(1+(k==3))+g;
                end
            end
        end
        nAns = nAns+numel(ans0);
    end
end
R.methods = meth; R.M = squeeze(mean(M,1)); R.cost = mean(cost,1); R.perVideo = M;
R.budget = bud; R.B = squeeze(mean(B,1)); R.ablation = abl; R.AB = squeeze(mean(AB,1));
R.Cm1 = Cm1; R.Cm2 = Cm2; R.eceRaw = ece(cfU,ok); R.ece = ece(cf,ok); R.auc = auc(uu,er);
R.conf = cf; R.ok = ok; R.classes = cfg.classes;
R.degraded = 100*[deg(:,2)./deg(:,1) deg(:,3)./deg(:,1)];
R.claims = clm; R.answers = 100*right/nAns; R.nAnswers = nAns; R.time = 1000*sec/nV;
save(fullfile(cfg.resultDir,'results.mat'),'R','-v7');
writeCsv(R,cfg); vv_result_figures(R,cfg);
log('Evaluation finished. See the results folder.');
end

function e = ece(c,ok)
e = 0; for i=1:10, in = c>(i-1)/10 & c<=i/10; if any(in), e = e+mean(in)*abs(mean(c(in))-mean(ok(in))); end, end
e = 100*e;
end
function a = auc(s,y)
[s,o] = sort(s); y = y(o); [~,~,j] = unique(s); r = accumarray(j,(1:numel(s))',[],@mean); r = r(j);
n1 = sum(y); n0 = sum(~y); a = (sum(r(logical(y)))-n1*(n1+1)/2)/(n1*n0);
end
function writeCsv(R,cfg)
f = fopen(fullfile(cfg.resultDir,'1_repair_comparison.csv'),'w');
fprintf(f,'Method,Frame accuracy (%%),Edit score (%%),F1 at IoU 0.5 (%%),Re-check cost (%% of full)\n');
for i=1:5, fprintf(f,'%s,%.1f,%.1f,%.1f,%.1f\n',R.methods{i},R.M(i,:),R.cost(i)); end, fclose(f);
f = fopen(fullfile(cfg.resultDir,'2_ablation.csv'),'w');
fprintf(f,'Setting,Frame accuracy (%%),Edit score (%%),F1 at IoU 0.5 (%%)\n');
for i=1:numel(R.ablation), fprintf(f,'%s,%.1f,%.1f,%.1f\n',R.ablation{i},R.AB(i,:)); end, fclose(f);
f = fopen(fullfile(cfg.resultDir,'3_claims.csv'),'w');
fprintf(f,'Claim checking,Claims after checking,Claims checked,Stale claims left,Claims correct vs ground truth (%%)\n');
nm = {'No revalidation','Re-verify every claim','Interval-aware (proposed)'};
for i=1:3, fprintf(f,'%s,%d,%d,%d,%.1f\n',nm{i},R.claims(i,1),R.claims(i,2),R.claims(i,3),100*R.claims(i,4)/R.claims(i,1)); end, fclose(f);
f = fopen(fullfile(cfg.resultDir,'4_other.csv'),'w'); fprintf(f,'Measure,Value\n');
fprintf(f,'Calibration error before temperature scaling (%%),%.2f\nCalibration error after temperature scaling (%%),%.2f\n',R.eceRaw,R.ece);
fprintf(f,'AUC of the doubt score for finding wrong frames,%.3f\n',R.auc);
z = {'Blocked view','Low light','Clean parts'};
for i=1:3, fprintf(f,'%s: frame accuracy before repair (%%),%.1f\n%s: frame accuracy after repair (%%),%.1f\n',z{i},R.degraded(i,1),z{i},R.degraded(i,2)); end
fprintf(f,'Questions asked,%d\nAnswers fully correct before repair (%%),%.1f\nAnswers fully correct after repair and revalidation (%%),%.1f\n',R.nAnswers,R.answers);
fclose(f);
end
