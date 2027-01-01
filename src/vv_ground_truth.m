function [lab, ev] = vv_ground_truth(name, T, cfg)
%VV_GROUND_TRUTH  True frame labels of a long video ([] when not annotated).
persistent A
if isempty(A), A = vv_read_csv(fullfile(cfg.longDir,'annotations.csv')); end
r = find(strcmp(A(:,1),name)); lab = []; ev = [];
if isempty(r), return; end
lab = zeros(1,T);
for i=r(:)'
    lab(str2double(A{i,2}):min(T,str2double(A{i,3}))) = find(strcmp(cfg.classes,A{i,6}));
end
ev = vv_labels_to_events(lab,ones(1,T));
end
