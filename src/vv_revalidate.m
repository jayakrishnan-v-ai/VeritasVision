function [answers, st] = vv_revalidate(answers, mem, fps, cfg, mode)
%VV_REVALIDATE  Module 7. Interval-aware claim revalidation.
%  Only claims that depend on a changed interval are checked again. Claims
%  about the whole video (counts, order, longest) depend on the labels that
%  changed. mode: 'interval' (default), 'all' (check every claim), 'none'.
%  st: total claims, checked claims, claims withdrawn or revised.
if nargin<5, mode = 'interval'; end
ev = vv_memory_active(mem); ch = mem.changed;
st = struct('total',0,'checked',0,'revised',0);
for i=1:numel(answers)
    redo = false; seen = false;
    for j=1:numel(answers{i}.claims)
        c = answers{i}.claims(j); st.total = st.total+1;
        if strcmp(mode,'none') || (strcmp(mode,'interval') && ~affected(c,ch))
            answers{i}.claims(j).status = 'not affected'; continue;
        end
        st.checked = st.checked+1; seen = true;
        if vv_verify_claim(c,ev,cfg), answers{i}.claims(j).status = 'verified';
        else, answers{i}.claims(j).status = 'withdrawn'; st.revised = st.revised+1; redo = true; end
    end
    answers{i}.updated = false; answers{i}.refreshed = false;
    if redo      % write the answer again from the active memory
        old = answers{i}; new = vv_agentic_rag(old.question,ev,fps,cfg);
        new.refreshed = false; new.oldText = old.text; new.oldClaims = old.claims; new.updated = true;
        for j=1:numel(new.claims), new.claims(j).status = 'revised'; end
        answers{i} = new;
    elseif seen  % the claims still hold, but their start and end times may have moved
        new = vv_agentic_rag(answers{i}.question,ev,fps,cfg);
        for j=1:numel(new.claims), new.claims(j).status = 'verified'; end
        answers{i}.refreshed = ~strcmp(new.text,answers{i}.text);
        answers{i}.text = new.text; answers{i}.claims = new.claims;
    end
end
end

function a = affected(c,ch)
a = false; if isempty(ch), return; end
hit = any([ch.a]<=c.b & [ch.b]>=c.a);
switch c.type
    case {'at','span'},       a = hit;
    case {'count','exist'},   a = any([ch.label]==c.label);
    case {'after','before'},  a = hit || any([ch.label]==c.label);
    otherwise,                a = true;
end
end
