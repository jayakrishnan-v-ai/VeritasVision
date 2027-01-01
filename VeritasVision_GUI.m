function VeritasVision_GUI()
%VERITASVISION_GUI  Main window of the project. Type VeritasVision_GUI and press Enter.
%  Use the numbered buttons from top to bottom, or "Run all steps".
vv_setup(); cfg = vv_config();
if ~exist(cfg.modelFile,'file'), errordlg('Trained model not found. Run train_models first.','VeritasVision'); return; end
z.cfg = cfg; m = load(cfg.modelFile); z.models = m.models;
bg = [0.96 0.97 0.99]; card = [1 1 1]; navy = [0.12 0.23 0.42];
f = figure('Name','VeritasVision','NumberTitle','off','MenuBar','none','ToolBar','none','Color',bg, ...
    'Units','pixels','Position',[40 40 1240 720]);
z.f = f; N = {'Units','normalized'};
uicontrol(f,'Style','text',N{:},'Position',[0 .935 1 .055],'String', ...
    'VeritasVision: Human Activity Recognition with Evidence Repair','FontSize',16,'FontWeight','bold', ...
    'ForegroundColor',navy,'BackgroundColor',bg);
% ---- step buttons
lab = {'1  Load video','2  Detect and track person','3  Recognise activities','4  Check uncertainty', ...
       '5  Repair evidence','6  Show event memory','7  Ask question','8  Revalidate claims','9  Evaluation results', ...
       'Run all steps','Save report'};
fn  = {@onLoad,@onTrack,@onRecognise,@onUncertain,@onRepair,@onMemory,@onAsk,@onRevalidate,@onEvaluate,@onAll,@onSave};
col = [0.86 0.91 0.98; 0.86 0.91 0.98; 0.86 0.91 0.98; 1.00 0.93 0.80; 1.00 0.93 0.80; 0.87 0.95 0.88; ...
       0.87 0.95 0.88; 0.87 0.95 0.88; 0.93 0.89 0.97; 0.12 0.43 0.71; 0.82 0.85 0.90];
for i=1:numel(lab)
    fc = navy; if i==10, fc = [1 1 1]; end
    uicontrol(f,'Style','pushbutton',N{:},'Position',[.012 .875-(i-1)*.062 .165 .052],'String',lab{i}, ...
        'FontSize',10,'FontWeight','bold','BackgroundColor',col(i,:),'ForegroundColor',fc,'Callback',@(s,e) guard(f,fn{i}));
end
uicontrol(f,'Style','text',N{:},'Position',[.012 .205 .165 .03],'String','Budget (% of full re-check)', ...
    'BackgroundColor',bg,'ForegroundColor',navy,'FontSize',9);
z.budget = uicontrol(f,'Style','edit',N{:},'Position',[.055 .165 .08 .04],'String',num2str(100*cfg.budget), ...
    'BackgroundColor',card,'FontSize',10);
uicontrol(f,'Style','pushbutton',N{:},'Position',[.012 .105 .165 .045],'String','Play video','FontSize',10, ...
    'BackgroundColor',card,'ForegroundColor',navy,'Callback',@(s,e) guard(f,@onPlay));
% ---- video, timeline, doubt graph
z.axV = axes('Parent',f,N{:},'Position',[.195 .53 .31 .37]);
z.axT = axes('Parent',f,N{:},'Position',[.60 .735 .385 .155]);
z.axU = axes('Parent',f,N{:},'Position',[.60 .535 .385 .11]);
z.info = uicontrol(f,'Style','text',N{:},'Position',[.195 .485 .31 .035],'String','','BackgroundColor',bg,'ForegroundColor',navy,'FontSize',10);
z.sl = uicontrol(f,'Style','slider',N{:},'Position',[.195 .455 .31 .027],'Min',0,'Max',1,'Value',0,'Callback',@(s,e) guard(f,@onSlide));
% ---- memory table
title2(f,[.195 .415 .38 .03],'Versioned event memory',bg,navy);
z.tab = uitable(f,N{:},'Position',[.195 .07 .385 .345],'ColumnName',{'Event','Version','Status','Activity','Start s','End s','Conf','Reason'}, ...
    'ColumnWidth',{42,50,82,132,46,46,40,150},'RowName',[],'Data',cell(0,8),'FontSize',9);
% ---- questions
title2(f,[.60 .415 .385 .03],'Ask about the video',bg,navy);
z.q = uicontrol(f,'Style','edit',N{:},'Position',[.60 .368 .30 .045],'String','List all the activities in the video.', ...
    'HorizontalAlignment','left','BackgroundColor',card,'FontSize',10);
uicontrol(f,'Style','pushbutton',N{:},'Position',[.905 .368 .08 .045],'String','Ask','FontSize',10,'FontWeight','bold', ...
    'BackgroundColor',[0.12 0.43 0.71],'ForegroundColor',[1 1 1],'Callback',@(s,e) guard(f,@onAsk));
z.out = uicontrol(f,'Style','listbox',N{:},'Position',[.60 .07 .385 .29],'String',{''},'Max',2,'Min',0,'Value',[], ...
    'BackgroundColor',card,'FontSize',9,'HorizontalAlignment','left');
z.stat = uicontrol(f,'Style','text',N{:},'Position',[0 0 1 .045],'String','Load a video to begin.', ...
    'BackgroundColor',[0.88 0.92 0.97],'ForegroundColor',navy,'FontSize',10);
z = blank(z); guidata(f,z);
im = 0.93*ones(144,180,3); image(z.axV,im); axis(z.axV,'image','off'); set([z.axT z.axU],'Visible','off');
end

function title2(f,p,s,bg,c)
uicontrol(f,'Style','text','Units','normalized','Position',p,'String',s,'HorizontalAlignment','left', ...
    'FontWeight','bold','FontSize',11,'BackgroundColor',bg,'ForegroundColor',c);
end
function z = blank(z)
z.vid = []; z.trk = []; z.rec = []; z.unc = []; z.rep = []; z.mem = []; z.ans = {}; z.gt = []; z.log = {}; z.k = 1;
end
function guard(f,fn)
% run a step and show a clear message when something is missing
z = guidata(f);
try
    fn(f);
catch err
    set(z.stat,'String',err.message,'ForegroundColor',[0.75 0.1 0.1]); drawnow;
end
end
function say(z,s), set(z.stat,'String',s,'ForegroundColor',[0.12 0.23 0.42]); drawnow; end
function need(x,s), if isempty(x), error('Please do this step first: %s',s); end, end

% ================= steps =================
function onLoad(f)
z = guidata(f);
[n,p] = uigetfile({'*.avi;*.mp4;*.mov','Video files'},'Choose a video',[z.cfg.longDir filesep]);
if isequal(n,0), return; end
file = fullfile(p,n);
say(z,'Reading the video ...'); z = blank(z); z.vid = vv_read_video(file,z.cfg); [~,z.name] = fileparts(file);
% the model for this person never saw this person during training
z.model = z.models(end); z.who = 'general model';
for i=1:numel(z.cfg.persons)
    if strncmp(z.name,[z.cfg.persons{i} '_'],numel(z.cfg.persons{i})+1), z.model = z.models(i); z.who = 'model trained without this person'; end
end
z.gt = vv_ground_truth(z.name,z.vid.T,z.cfg);
set(z.sl,'Min',1,'Max',z.vid.T,'Value',1,'SliderStep',[1 25]/z.vid.T); set(z.tab,'Data',cell(0,8)); set(z.out,'String',{''},'Value',[]);
cla(z.axT); cla(z.axU); set([z.axT z.axU],'Visible','off'); guidata(f,z); showFrame(f,1);
say(z,sprintf('Loaded %s: %d frames, %.1f s. Using the %s.',z.name,z.vid.T,z.vid.T/z.vid.fps,z.who));
end
function onTrack(f)
z = guidata(f); need(z.vid,'1 Load video'); say(z,'Detecting and tracking the person ...');
z.trk = vv_detect_track(z.vid,z.cfg); z.rec = []; z.unc = []; z.rep = []; z.mem = []; z.ans = {};
guidata(f,z); showFrame(f,z.k); say(z,sprintf('Person tracked. Tracking breaks found: %d.',sum(z.trk.brk)));
end
function onRecognise(f)
z = guidata(f); need(z.trk,'2 Detect and track person'); say(z,'Recognising activities (first pass) ...');
z.rec = vv_recognise(z.trk,z.model,z.cfg); z.mem = vv_memory_init(z.rec.events); z.unc = []; z.rep = []; z.ans = {};
guidata(f,z); drawTime(f); showMem(z); showFrame(f,z.k);
say(z,sprintf('First pass: %d events found. %s',numel(z.rec.events),accText(z,z.rec)));
end
function onUncertain(f)
z = guidata(f); need(z.rec,'3 Recognise activities');
z.unc = vv_uncertainty(z.rec,z.trk,z.model,z.cfg); guidata(f,z); drawTime(f);
say(z,sprintf('%d unreliable intervals found (%.0f%% of the video).',size(z.unc.intervals,1), ...
    100*sum(diff(z.unc.intervals,1,2)+1)/z.vid.T));
end
function onRepair(f)
z = guidata(f); need(z.unc,'4 Check uncertainty');
if ~isempty(z.rep), say(z,'Already repaired. Run step 3 again to change the budget.'); return; end
b = str2double(get(z.budget,'String'));
if isnan(b) || b<0 || b>100, error('Budget must be a number from 0 to 100.'); end
c = vv_model_config(z.cfg,z.model); c.budget = b/100; say(z,'Repairing the unreliable intervals ...');
z.rep = vv_repair(z.trk,z.rec,z.unc.intervals,z.unc.score,z.model,c,z.vid);
z.mem = vv_memory_revise(z.mem,z.rep.events,z.cfg); guidata(f,z); drawTime(f); showMem(z); showFrame(f,z.k);
say(z,sprintf('Repaired %d intervals using %.0f%% of the full re-check cost. %s',size(z.rep.done,1),100*z.rep.cost/z.rep.fullCost,accText(z,z.rep)));
end
function onMemory(f)
z = guidata(f); need(z.mem,'3 Recognise activities'); showMem(z);
s = {z.mem.rec.status}; say(z,sprintf('Memory: %d active records, %d superseded records kept as history.',sum(strcmp(s,'active')),sum(strcmp(s,'superseded'))));
end
function onAsk(f)
z = guidata(f); need(z.mem,'3 Recognise activities');
q = strtrim(get(z.q,'String')); if isempty(q), error('Type a question first.'); end
a = vv_agentic_rag(q,vv_memory_active(z.mem),z.vid.fps,z.cfg); a.updated = false; a.refreshed = false;
if ~isempty(a.claims), z.ans{end+1} = a; end
z.log = [z.log, {['Q: ' q]}, wrap(['A: ' a.text]), cellfun(@(s) ['     ' s],a.trace,'UniformOutput',false), {' '}];
guidata(f,z); showLog(z); say(z,sprintf('Answer has %d claim(s), each linked to a time interval.',numel(a.claims)));
end
function onRevalidate(f)
z = guidata(f); need(z.ans,'7 Ask question');
if isempty(z.rep), say(z,'Nothing to revalidate: the memory has not been revised yet. Do step 5 first.'); return; end
[z.ans,st] = vv_revalidate(z.ans,z.mem,z.vid.fps,z.cfg);
z.log = [z.log, {sprintf('--- Revalidation: %d claims, %d checked, %d withdrawn ---',st.total,st.checked,st.revised)}];
for i=1:numel(z.ans)
    a = z.ans{i};
    if a.updated, z.log = [z.log, {['REVISED  Q: ' a.question]}, wrap(['   Old: ' a.oldText]), wrap(['   New: ' a.text])];
    else
        z.log = [z.log, {['STILL VALID  Q: ' a.question]}];
        if a.refreshed, z.log = [z.log, wrap(['   Times refreshed: ' a.text])]; end
    end
end
guidata(f,z); showLog(z);
say(z,sprintf('%d of %d claims were checked again; %d stale claims were withdrawn.',st.checked,st.total,st.revised));
end
function onEvaluate(f)
z = guidata(f); r = fullfile(z.cfg.resultDir,'results.mat');
if ~exist(r,'file'), say(z,'Running the evaluation, this takes a few minutes ...'); vv_evaluate(@(s) say(z,s)); end
s = load(r); R = s.R; g = figure('Name','Evaluation results','NumberTitle','off','MenuBar','none','Color','w','Position',[80 60 1160 660]);
uicontrol(g,'Style','text','Units','normalized','Position',[.02 .93 .96 .05],'String','Leave-one-person-out results on 27 long videos','FontSize',14,'FontWeight','bold','BackgroundColor','w');
d = [R.methods(:) arrayfun(@(x) sprintf('%.1f',x),[R.M R.cost(:)],'UniformOutput',false)];
uitable(g,'Units','normalized','Position',[.02 .68 .46 .23],'Data',d,'ColumnName',{'Method','Frame acc %','Edit %','F1@0.5 %','Cost %'},'ColumnWidth',{150,95,75,80,70},'RowName',[]);
nm = {'No revalidation';'Re-verify all';'Interval-aware'};
uitable(g,'Units','normalized','Position',[.52 .68 .46 .23],'Data',[nm arrayfun(@(x) sprintf('%d',x),R.claims(:,2:3),'UniformOutput',false) arrayfun(@(x) sprintf('%.1f',x),100*R.claims(:,4)./R.claims(:,1),'UniformOutput',false)], ...
    'ColumnName',{'Claim checking','Checked','Stale left','Correct %'},'ColumnWidth',{150,90,90,90},'RowName',[]);
p = {'fig2_budget_curve.png','fig4_confusion_after_repair.png','fig7_degraded_parts.png'};
for i=1:3
    a = axes('Parent',g,'Position',[.02+(i-1)*.325 .03 .31 .60]); image(a,imread(fullfile(z.cfg.resultDir,p{i}))); axis(a,'image','off');
end
say(z,'Evaluation results opened in a new window. All graphs are in the results folder.');
end
function onAll(f)
z = guidata(f); if isempty(z.vid), onLoad(f); z = guidata(f); if isempty(z.vid), return; end, end
onTrack(f); onRecognise(f); onUncertain(f); q0 = get(z.q,'String');
z = guidata(f); k = z.cfg.names{z.rec.events(1).label};
qs = {q0,'Which activity lasts the longest?',['What does the person do after ' k '?'],'What is the person doing at 3 seconds?'};
for i=1:numel(qs), set(z.q,'String',qs{i}); onAsk(f); end
set(z.q,'String',q0); onRepair(f); onRevalidate(f); z = guidata(f);
s = 'All steps finished.'; if ~isempty(z.gt), s = sprintf('%s First pass: %s After repair: %s',s,accText(z,z.rec),accText(z,z.rep)); end
say(z,s);
end
function onSlide(f)
z = guidata(f); need(z.vid,'1 Load video'); showFrame(f,round(get(z.sl,'Value')));
end
function onPlay(f)
z = guidata(f); need(z.vid,'1 Load video');
for t=1:2:z.vid.T
    if ~ishandle(f), return; end
    showFrame(f,t); set(z.sl,'Value',t); drawnow; pause(0.03);
end
end
function onSave(f)
z = guidata(f); need(z.rec,'3 Recognise activities');
d = fullfile(z.cfg.resultDir,['report_' z.name]); if ~exist(d,'dir'), mkdir(d); end
h = figure('Visible','off','Color','w','Position',[80 80 1000 420],'PaperUnits','inches','PaperPosition',[0 0 10 4.2]);
a1 = axes('Parent',h,'Position',[.17 .52 .80 .40]); a2 = axes('Parent',h,'Position',[.17 .13 .80 .24]); plotTime(z,a1,a2);
print(h,'-dpng','-r130',fullfile(d,'timeline.png')); close(h);
r = z.mem.rec; g = fopen(fullfile(d,'event_memory.csv'),'w'); fprintf(g,'event,version,status,activity,start_s,end_s,confidence,parent,reason\n');
for i=1:numel(r), fprintf(g,'%d,%d,%s,%s,%.2f,%.2f,%.3f,%d,%s\n',r(i).id,r(i).version,r(i).status,z.cfg.names{r(i).label},(r(i).a-1)/z.vid.fps,r(i).b/z.vid.fps,r(i).conf,r(i).parent,r(i).reason); end
fclose(g); g = fopen(fullfile(d,'report.html'),'w');
fprintf(g,'<html><head><meta charset="utf-8"><title>VeritasVision report</title><style>body{font-family:Arial;max-width:1000px;margin:30px auto;color:#1f3b6b}table{border-collapse:collapse}td,th{border:1px solid #ccd6e6;padding:5px 10px}th{background:#e6eefb}.superseded{color:#999}</style></head><body>');
fprintf(g,'<h1>VeritasVision report</h1><p>Video: %s (%.1f s), %s</p><p>First pass. %s',esc(z.name),z.vid.T/z.vid.fps,z.who,accText(z,z.rec));
if ~isempty(z.rep), fprintf(g,' After repair. %s Cost: %.0f%% of a full re-check.',accText(z,z.rep),100*z.rep.cost/z.rep.fullCost); end
fprintf(g,'</p><img src="timeline.png" width="100%%"><h2>Event memory</h2><table><tr><th>Event</th><th>Version</th><th>Status</th><th>Activity</th><th>Start s</th><th>End s</th><th>Confidence</th><th>Reason</th></tr>');
for i=1:numel(r), fprintf(g,'<tr class="%s"><td>%d</td><td>%d</td><td>%s</td><td>%s</td><td>%.1f</td><td>%.1f</td><td>%.2f</td><td>%s</td></tr>',r(i).status,r(i).id,r(i).version,r(i).status,z.cfg.names{r(i).label},(r(i).a-1)/z.vid.fps,r(i).b/z.vid.fps,r(i).conf,r(i).reason); end
fprintf(g,'</table><h2>Questions and claims</h2>');
for i=1:numel(z.ans)
    a = z.ans{i}; fprintf(g,'<p><b>%s</b><br>',esc(a.question)); if a.updated, fprintf(g,'<span class="superseded">Old answer: %s</span><br>',esc(a.oldText)); end
    fprintf(g,'%s</p>',esc(a.text));
end
fprintf(g,'</body></html>'); fclose(g);
say(z,['Report saved in results' filesep 'report_' z.name]);
end

% ================= display =================
function s = accText(z,r)
if isempty(z.gt), s = ''; else, s = sprintf('Frame accuracy %.1f%%.',100*mean(r.label==z.gt)); end
end
function s = esc(s), s = strrep(strrep(strrep(s,'&','&amp;'),'<','&lt;'),'>','&gt;'); end
function c = wrap(s)
c = {}; w = 78;
while numel(s)>w
    k = find(s(1:w)==' ',1,'last'); if isempty(k) || k<20, k = w; end
    c{end+1} = s(1:k); s = ['      ' s(k+1:end)]; %#ok<AGROW>
end
c{end+1} = s;
end
function showLog(z)
set(z.out,'String',z.log,'Value',[]); 
try
    set(z.out,'ListboxTop',max(1,numel(z.log)-14));
catch
end
end
function showFrame(f,t)
z = guidata(f); t = min(max(t,1),z.vid.T); z.k = t; guidata(f,z);
image(z.axV,z.vid.rgb(:,:,:,t)); axis(z.axV,'image','off'); s = sprintf('Time %.2f s',(t-1)/z.vid.fps);
if ~isempty(z.trk)
    c = [0.2 0.85 0.35]; if z.trk.vis(t)<0.4, c = [0.95 0.6 0.1]; end
    b = z.trk.box(t,:); hold(z.axV,'on'); rectangle('Parent',z.axV,'Position',[b(1:2) max(b(3:4),2)],'EdgeColor',c,'LineWidth',2); hold(z.axV,'off');
end
r = z.rec; if ~isempty(z.rep), r = z.rep; end
if ~isempty(r), s = sprintf('%s    %s (%.0f%%)',s,z.cfg.names{r.label(t)},100*r.conf(t)); end
if ~isempty(z.gt), s = sprintf('%s    true: %s',s,z.cfg.classes{z.gt(t)}); end
set(z.info,'String',s);
end
function showMem(z)
r = z.mem.rec; [~,o] = sortrows([[r.a]' [r.version]']); d = cell(numel(r),8);
for i=1:numel(r)
    e = r(o(i)); d(i,:) = {e.id,e.version,e.status,z.cfg.names{e.label},sprintf('%.1f',(e.a-1)/z.vid.fps),sprintf('%.1f',e.b/z.vid.fps),sprintf('%.2f',e.conf),e.reason};
end
set(z.tab,'Data',d);
end
function drawTime(f), z = guidata(f); set([z.axT z.axU],'Visible','on'); plotTime(z,z.axT,z.axU); drawnow; end
function plotTime(z,a1,a2)
C = [0.55 0.34 0.29;0.89 0.47 0.76;0.74 0.74 0.13;0.58 0.40 0.74;0.84 0.15 0.16;0.09 0.75 0.81;1 0.50 0.05;0.12 0.47 0.71;0.17 0.63 0.17;0.60 0.75 0.40];
rows = {}; nm = {};
if ~isempty(z.gt), rows{end+1} = z.gt; nm{end+1} = 'True'; end
rows{end+1} = z.rec.label; nm{end+1} = 'First pass';
if ~isempty(z.rep), rows{end+1} = z.rep.label; nm{end+1} = 'Repaired'; end
cla(a1); n = numel(rows); T = z.vid.T; fs = z.vid.fps;
for i=1:n
    ev = vv_labels_to_events(rows{i},ones(1,T));
    for e=ev
        rectangle('Parent',a1,'Position',[(e.a-1)/fs n-i+0.55 (e.b-e.a+1)/fs 0.9],'FaceColor',C(e.label,:),'EdgeColor',[1 1 1]);
        if (e.b-e.a+1)/T>0.07, text((e.a+e.b)/2/fs,n-i+1,z.cfg.classes{e.label},'Parent',a1,'HorizontalAlignment','center','Color','w','FontSize',9,'FontWeight','bold'); end
    end
end
set(a1,'XLim',[0 T/fs],'YLim',[0.5 n+0.5],'YTick',1:n,'YTickLabel',nm(end:-1:1),'FontSize',9,'Box','on'); title(a1,'Activity timeline');
cla(a2); if isempty(z.unc), set(a2,'Visible','off'); return; end
iv = z.unc.intervals;
for i=1:size(iv,1)
    c = [1 0.88 0.68]; if ~isempty(z.rep) && ~isempty(z.rep.done) && any(z.rep.done(:,1)==iv(i,1)), c = [0.80 0.93 0.82]; end
    rectangle('Parent',a2,'Position',[(iv(i,1)-1)/fs 0 (iv(i,2)-iv(i,1)+1)/fs 1],'FaceColor',c,'EdgeColor','none');
end
hold(a2,'on'); plot(a2,(0:T-1)/fs,z.unc.u,'Color',[0.75 0.25 0.1],'LineWidth',1.5); plot(a2,[0 T/fs],[1 1]*z.cfg.uncThr,'--','Color',[0.4 0.4 0.4]); hold(a2,'off');
set(a2,'XLim',[0 T/fs],'YLim',[0 1],'FontSize',9,'Box','on'); xlabel(a2,'Time (s)');
if isempty(z.rep), title(a2,'Doubt score (orange = unreliable)'); else, title(a2,'Doubt score (green = repaired, orange = over budget)'); end
end
