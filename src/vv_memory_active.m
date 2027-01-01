function ev = vv_memory_active(mem)
%VV_MEMORY_ACTIVE  Current events in time order.
ev = mem.rec(strcmp({mem.rec.status},'active'));
[~,o] = sort([ev.a]); ev = ev(o);
end
