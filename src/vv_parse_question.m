function q = vv_parse_question(text, cfg)
%VV_PARSE_QUESTION  Planner step of Module 6: intent, activity and time.
s = lower(text); s = regexprep(s,'[^a-z0-9\. ]',' ');
q.text = text; q.label = 0; q.t = NaN; q.intent = 'unknown';
% ---- activity words; longer patterns first
V = {'jumping jack|jack',2; 'jump(ing)? in place|jump on the spot',4; 'gallop|sideway|side',6; ...
     'two hand|both hand|two arm|both arm',10; 'one hand|one arm|single hand',9; 'bend|bow',1; ...
     'jump(ing|s|ed)?',3; 'run|jog|sprint',5; 'skip',7; 'walk|stroll',8; 'wav(e|ing)',9};
for i=1:size(V,1)
    if ~isempty(regexp(s,['\<(' V{i,1} ')'],'once')), q.label = V{i,2}; break; end
end
tok = regexp(s,'(\d+(\.\d+)?)\s*(s|sec|second|seconds)?\>','tokens','once');
if ~isempty(tok), q.t = str2double(tok{1}); end
has = @(p) ~isempty(regexp(s,p,'once'));
if     has('how many|how often|count') && q.label>0, q.intent = 'count';
elseif has('how many'),                         q.intent = 'list';
elseif has('after|next|follow') && q.label>0,   q.intent = 'after';
elseif has('before|previous') && q.label>0,     q.intent = 'before';
elseif has('longest|most time|mostly'),         q.intent = 'longest';
elseif has('list|all the|all activ|summar|describe|activities'), q.intent = 'list';
elseif ~isnan(q.t) && q.label==0,               q.intent = 'at';
elseif has('when|what time|start|end') && q.label>0, q.intent = 'when';
elseif q.label>0,                               q.intent = 'exist';
end
if q.label>0, q.name = cfg.names{q.label}; else, q.name = ''; end
end
