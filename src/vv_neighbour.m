function [val,i,j] = vv_neighbour(ev, label, dirn)
%VV_NEIGHBOUR  Activity just after or before the first occurrence of a label.
val = 0; j = 0; i = find([ev.label]==label,1);
if isempty(i), i = 0; return; end
if strcmp(dirn,'after'), j = i+1; else, j = i-1; end
if j<1 || j>numel(ev), j = 0; else, val = ev(j).label; end
end
