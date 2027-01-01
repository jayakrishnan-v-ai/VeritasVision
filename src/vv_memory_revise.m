function mem = vv_memory_revise(mem, events, cfg)
%VV_MEMORY_REVISE  Module 5. Write repaired events without deleting history.
%  Unchanged events stay active. A changed event gets version+1 and the old
%  record is kept as 'superseded'. mem.changed lists every changed interval.
act = find(strcmp({mem.rec.status},'active')); used = false(1,numel(events)); keep = false(1,numel(act));
for k=1:numel(act)
    o = mem.rec(act(k));
    for j=find(~used)
        if events(j).label==o.label && abs(events(j).a-o.a)<=cfg.boundaryTol && abs(events(j).b-o.b)<=cfg.boundaryTol
            used(j) = true; keep(k) = true; mem.rec(act(k)).conf = max(o.conf,events(j).conf); break;
        end
    end
end
old = act(~keep); hasNew = false(1,numel(old));
ch = struct('label',{},'a',{},'b',{});
for i=old
    mem.rec(i).status = 'superseded'; o = mem.rec(i);
    ch(end+1) = struct('label',o.label,'a',o.a,'b',o.b); %#ok<AGROW>
end
for j=find(~used)
    e = events(j); ov = zeros(1,numel(old));
    for k=1:numel(old), o = mem.rec(old(k)); ov(k) = max(0,min(o.b,e.b)-max(o.a,e.a)+1); end
    r = struct('id',mem.nextId,'version',1,'status','active','label',e.label,'a',e.a,'b',e.b, ...
        'conf',e.conf,'parent',0,'reason','new event found by repair');
    [m,k] = max(ov);
    if ~isempty(old) && m>0
        o = mem.rec(old(k)); r.parent = o.id;
        if ~hasNew(k), r.id = o.id; r.version = o.version+1; hasNew(k) = true; end
        if o.label~=e.label, r.reason = 'label corrected'; else, r.reason = 'boundary corrected'; end
        if r.version==1, r.reason = 'split from earlier event'; end
    end
    if r.id==mem.nextId, mem.nextId = mem.nextId+1; end
    mem.rec(end+1) = r;
    ch(end+1) = struct('label',e.label,'a',e.a,'b',e.b); %#ok<AGROW>
end
mem.changed = ch;
end
