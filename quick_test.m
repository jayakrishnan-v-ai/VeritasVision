%QUICK_TEST  Check the whole pipeline on one video without the GUI (under a minute).
vv_setup(); cfg0 = vv_config(); S = load(cfg0.modelFile); name = 'eli_02';
model = S.models(strcmp(cfg0.persons,'eli')); cfg = vv_model_config(cfg0,model);
vid = vv_read_video(fullfile(cfg.longDir,[name '.avi']),cfg);
trk = vv_detect_track(vid,cfg);                                             % Module 1
rec = vv_recognise(trk,model,cfg);                                          % Module 2
unc = vv_uncertainty(rec,trk,model,cfg);                                    % Module 3
mem = vv_memory_init(rec.events);                                           % Module 5
Q = vv_read_csv(fullfile(cfg.longDir,'questions.csv')); Q = Q(strcmp(Q(:,1),name),:);
answers = cell(1,size(Q,1));
for i=1:size(Q,1), answers{i} = vv_agentic_rag(Q{i,2},vv_memory_active(mem),vid.fps,cfg); end  % Module 6
rep = vv_repair(trk,rec,unc.intervals,unc.score,model,cfg,vid);             % Module 4
mem = vv_memory_revise(mem,rep.events,cfg);
[answers,st] = vv_revalidate(answers,mem,vid.fps,cfg);                      % Module 7
gt = vv_ground_truth(name,vid.T,cfg); a = vv_metrics(rec.label,gt); b = vv_metrics(rep.label,gt);  % Module 8
fprintf('Video %s\nFirst pass : accuracy %.1f%%, F1 %.1f%%\nAfter repair: accuracy %.1f%%, F1 %.1f%% (cost %.0f%% of full re-check)\n', ...
    name,a.acc,a.f1,b.acc,b.f1,100*rep.cost/rep.fullCost);
fprintf('Claims: %d total, %d checked again, %d withdrawn\n\n',st.total,st.checked,st.revised);
for i=1:numel(answers)
    fprintf('Q: %s\n',answers{i}.question);
    if answers{i}.updated, fprintf('   old: %s\n',answers{i}.oldText); end
    fprintf('   A: %s\n   True: %s\n',answers{i}.text,Q{i,3});
end
