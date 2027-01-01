function mem = vv_memory_init(events)
%VV_MEMORY_INIT  Module 5. Store the first-pass events as version 1.
mem.rec = struct('id',{},'version',{},'status',{},'label',{},'a',{},'b',{},'conf',{},'parent',{},'reason',{});
for i=1:numel(events)
    mem.rec(i) = struct('id',i,'version',1,'status','active','label',events(i).label, ...
        'a',events(i).a,'b',events(i).b,'conf',events(i).conf,'parent',0,'reason','first pass');
end
mem.nextId = numel(events)+1; mem.changed = struct('label',{},'a',{},'b',{});
end
