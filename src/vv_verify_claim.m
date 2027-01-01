function ok = vv_verify_claim(c, ev, cfg)
%VV_VERIFY_CLAIM  True when the events support the claim.
switch c.type
    case 'at'
        i = find([ev.a]<=c.t & [ev.b]>=c.t); ok = any([ev(i).label]==c.val);
    case 'span'
        ok = false;
        for i=find([ev.label]==c.label)
            in = min(ev(i).b,c.b)-max(ev(i).a,c.a)+1; un = max(ev(i).b,c.b)-min(ev(i).a,c.a)+1;
            if in/un>=cfg.claimIoU, ok = true; break; end
        end
    case 'count',  ok = sum([ev.label]==c.label)==c.val;
    case 'exist',  ok = double(any([ev.label]==c.label))==c.val;
    case {'after','before'}
        [v,i] = vv_neighbour(ev,c.label,c.type); ok = i>0 && v==c.val;
    case 'longest'
        [~,i] = max([ev.b]-[ev.a]); ok = ev(i).label==c.val;
    case 'total',  ok = numel(ev)==c.val;
    otherwise,     ok = false;
end
end
