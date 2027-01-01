function make_long_videos()
%MAKE_LONG_VIDEOS  Build the untrimmed test videos and their annotations.
%  Real Weizmann clips of the same person are joined, so one video holds six
%  activities with known start and end times. In each video one interval has a
%  blocked view (grey panel in front of the person) and one has low light with
%  noise. These parts are where the first pass is expected to be unsure.
%  Output: dataset/long_videos/*.avi, annotations.csv, degraded.csv, questions.csv
vv_setup(); cfg = vv_config();
if ~exist(cfg.longDir,'dir'), mkdir(cfg.longDir); end
rand('state',cfg.seed); randn('state',cfg.seed);   %#ok<RAND>
fa = fopen(fullfile(cfg.longDir,'annotations.csv'),'w');
fd = fopen(fullfile(cfg.longDir,'degraded.csv'),'w');
fq = fopen(fullfile(cfg.longDir,'questions.csv'),'w');
fprintf(fa,'video,first_frame,last_frame,start_s,end_s,label\n');
fprintf(fd,'video,first_frame,last_frame,type\n');
fprintf(fq,'video,question,ground_truth_answer\n');
for p=1:numel(cfg.persons)
    for n=1:3
        name = sprintf('%s_%02d',cfg.persons{p},n);
        seq = randperm(cfg.nClass); seq = seq(1:6);
        if n==3, seq(6) = seq(2); if seq(5)==seq(2), seq(5)=seq(1); end, end  % one repeated activity
        R = []; lab = [];
        for k=seq
            v = vv_read_video(fullfile(cfg.clipDir,cfg.classes{k}, ...
                [cfg.persons{p} '_' cfg.classes{k} '.avi']),cfg);
            R = cat(4,R,v.rgb); lab = [lab, k*ones(1,v.T)]; %#ok<AGROW>
        end
        vid.G = squeeze(mean(single(R),3)); vid.T = size(R,4); vid.fps = 25;
        trk = vv_detect_track(vid,cfg);
        T = vid.T; H = size(R,1); W = size(R,2);
        % ---- blocked view in the first half, low light in the second half
        L  = 22+floor(rand*12); a = 15+floor(rand*(T/2-L-20)); b = a+L;
        cx = round(2*mean(trk.cx(a:b))); w = 26;
        x1 = max(1,cx-w); x2 = min(W,cx+w); y1 = 25;
        R(y1:H,x1:x2,:,a:b) = 105;
        fprintf(fd,'%s,%d,%d,blocked view\n',name,a,b);
        L  = 26+floor(rand*14); a2 = floor(T/2)+floor(rand*(T/2-L-10)); b2 = a2+L;
        for t=a2:b2
            R(:,:,:,t) = uint8(0.22*double(R(:,:,:,t))+4*randn(H,W,3));
        end
        fprintf(fd,'%s,%d,%d,low light\n',name,a2,b2);
        % ---- write video
        out = VideoWriter(fullfile(cfg.longDir,[name '.avi']));   % Motion JPEG by default
        out.FrameRate = 25; try
            out.Quality = 92;
        catch
        end
        
        open(out); for t=1:T, writeVideo(out,R(:,:,:,t)); end, close(out);
        % ---- annotations
        ev = vv_labels_to_events(lab,ones(1,T));
        for i=1:numel(ev)
            fprintf(fa,'%s,%d,%d,%.2f,%.2f,%s\n',name,ev(i).a,ev(i).b,(ev(i).a-1)/25,ev(i).b/25,cfg.classes{ev(i).label});
        end
        % ---- questions with ground-truth answers
        N = cfg.names; absent = setdiff(1:cfg.nClass,lab); pick = @(z) z(1+floor(rand*numel(z)));
        q = {sprintf('What is the person doing at %.1f seconds?',(a+b)/50), ...
             sprintf('What is the person doing at %.1f seconds?',(a2+b2)/50), ...
             sprintf('What is the person doing at %.1f seconds?',(10+rand*(T-20))/25), ...
             sprintf('When is the person %s?',N{seq(2)}), ...
             sprintf('When is the person %s?',N{seq(5)}), ...
             sprintf('How many times is the person %s?',N{seq(2)}), ...
             sprintf('Is the person %s in this video?',N{pick(seq)}), ...
             sprintf('Is the person %s in this video?',N{pick(absent)}), ...
             sprintf('What does the person do after %s?',N{seq(3)}), ...
             'Which activity lasts the longest?', 'List all the activities in the video.'};
        for i=1:numel(q)
            ans1 = vv_agentic_rag(q{i},ev,25,cfg);
            fprintf(fq,'%s,"%s","%s"\n',name,q{i},ans1.text);
        end
        fprintf('%s: %d frames, %d events\n',name,T,numel(ev));
    end
end
fclose(fa); fclose(fd); fclose(fq);
end
