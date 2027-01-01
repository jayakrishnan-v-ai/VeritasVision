function out = vv_agentic_rag(question, ev, fps, cfg)
%VV_AGENTIC_RAG  Module 6. Plan, retrieve events, answer, and link claims.
%  Steps: planner (question -> intent) -> retriever (TF-IDF over the event
%  records) -> tool for the intent -> answer. Every statement in the answer is
%  returned as a claim with the time interval that supports it.
%  out.text, out.claims, out.trace, out.hits
q = vv_parse_question(question,cfg); n = numel(ev);
out.question = question; out.text = ''; out.trace = {};
out.claims = struct('type',{},'label',{},'t',{},'a',{},'b',{},'val',{},'text',{},'status',{});
out.trace{end+1} = sprintf('Plan: intent = %s, activity = %s, time = %g',q.intent,q.name,q.t);
[hit,sc] = retrieve(question,q,ev,cfg); out.hits = hit;
if ~isempty(hit)
    out.trace{end+1} = sprintf('Retrieve: %d events, best = %s (score %.2f)',numel(hit),cfg.names{ev(hit(1)).label},sc(1));
end
sec = @(e) [(e.a-1)/fps, e.b/fps]; k = q.label; nm = q.name; add = @(varargin) mk(varargin{:});
switch q.intent
    case 'at'
        f = min(max(round(q.t*fps)+1,1),ev(n).b); i = find([ev.a]<=f & [ev.b]>=f,1);
        if isempty(i), [~,i] = min(abs(([ev.a]+[ev.b])/2-f)); end
        s = sec(ev(i));
        tx = sprintf('At %.1f s the person is %s (%.1f-%.1f s).',q.t,cfg.names{ev(i).label},s);
        out.claims(1) = add('at',ev(i).label,f,ev(i).a,ev(i).b,ev(i).label,tx);
    case 'when'
        h = find([ev.label]==k);
        for i=h
            s = sec(ev(i));
            out.claims(end+1) = add('span',k,0,ev(i).a,ev(i).b,k,sprintf('The person is %s from %.1f to %.1f s.',nm,s));
        end
        if isempty(h), out.claims(1) = add('exist',k,0,1,ev(n).b,0,sprintf('The person is never %s in this video.',nm));
        else, out.claims(end+1) = add('count',k,0,1,ev(n).b,numel(h),sprintf('This happens %d time(s).',numel(h))); end
    case 'count'
        h = sum([ev.label]==k);
        out.claims(1) = add('count',k,0,1,ev(n).b,h,sprintf('The person is %s %d time(s).',nm,h));
    case 'exist'
        i = find([ev.label]==k,1); h = ~isempty(i);
        if h, s = sec(ev(i)); tx = sprintf('Yes, the person is %s (first at %.1f-%.1f s).',nm,s);
        else, tx = sprintf('No, the person is not %s in this video.',nm); end
        out.claims(1) = add('exist',k,0,1,ev(n).b,double(h),tx);
    case {'after','before'}
        [val,i,j] = vv_neighbour(ev,k,q.intent);
        if i==0, out.claims(1) = add('exist',k,0,1,ev(n).b,0,sprintf('The person is never %s in this video.',nm));
        elseif j==0, out.claims(1) = add(q.intent,k,0,ev(i).a,ev(i).b,0,sprintf('No activity is seen %s %s.',q.intent,nm));
        else
            s = sec(ev(j));
            tx = sprintf('%s%s %s the person is %s (%.1f-%.1f s).',upper(q.intent(1)),q.intent(2:end),nm,cfg.names{val},s);
            out.claims(1) = add(q.intent,k,0,min(ev(i).a,ev(j).a),max(ev(i).b,ev(j).b),val,tx);
        end
    case 'longest'
        [~,i] = max([ev.b]-[ev.a]); s = sec(ev(i));
        out.claims(1) = add('longest',ev(i).label,0,ev(i).a,ev(i).b,ev(i).label, ...
            sprintf('The longest activity is %s (%.1f-%.1f s).',cfg.names{ev(i).label},s));
    case 'list'
        for i=1:n
            s = sec(ev(i));
            out.claims(end+1) = add('span',ev(i).label,0,ev(i).a,ev(i).b,ev(i).label,sprintf('%.1f-%.1f s: %s.',s,cfg.names{ev(i).label}));
        end
        out.claims(end+1) = add('total',0,0,1,ev(n).b,n,sprintf('%d events in total.',n));
    otherwise
        out.text = ['I could not understand the question. Ask about an activity or a time, ' ...
                    'such as: When is the person walking?'];
        return;
end
out.text = strjoin({out.claims.text},' ');
out.trace{end+1} = sprintf('Answer: %d claim(s) linked to time intervals',numel(out.claims));
end

function c = mk(type,label,t,a,b,val,text)
c = struct('type',type,'label',label,'t',t,'a',a,'b',b,'val',val,'text',text,'status','new');
end

function [hit,sc] = retrieve(question,q,ev,cfg)
% TF-IDF cosine score between the question and the text of every event
if isempty(ev), hit = []; sc = []; return; end
docs = cell(1,numel(ev));
for i=1:numel(ev), docs{i} = words(cfg.names{ev(i).label}); end
qw = words([question ' ' q.name]); voc = unique([docs{:} qw]); D = zeros(numel(docs),numel(voc));
for i=1:numel(docs), D(i,:) = ismember(voc,docs{i}); end
idf = log(1+numel(docs)./(1+sum(D,1))); D = bsxfun(@times,D,idf);
v = ismember(voc,qw).*idf; sc = (D*v')./(sqrt(sum(D.^2,2))*norm(v)+eps);
if ~isnan(q.t)   % a time in the question is stronger evidence than words
    f = q.t*25; sc = sc+double([ev.a]'<=f+1 & [ev.b]'>=f);
end
[sc,hit] = sort(sc,'descend'); m = min(5,numel(hit)); hit = hit(1:m); sc = sc(1:m);
end
function w = words(s)
w = regexp(lower(s),'[a-z]+','match');
end
