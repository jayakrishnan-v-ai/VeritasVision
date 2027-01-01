function trk = vv_detect_track(vid, cfg, need, ref)
%VV_DETECT_TRACK  Module 1. Motion-based person detection and tracking.
%  The camera is fixed, so moving pixels belong to the person. For every frame
%  the function gives the motion map, optical flow (Lucas-Kanade), the person
%  centre, a box, and flags for tracking breaks and blocked view.
%  Repair mode (used by Module 4): need is a 1 x T mask of the frames to process
%  again with light correction, ref is the motion level of the first pass.
enhance = nargin>2; T = vid.T; [H,W,~] = size(vid.G);
if ~enhance, need = true(1,T); end
h2 = floor(H/2); w2 = floor(W/2);
trk.M = zeros(h2,w2,T,'single');  % motion amount
trk.U = trk.M;  trk.V = trk.M;    % flow, x and y
glob = zeros(1,T); energy = zeros(1,T);
g = exp(-(-2:2).^2/2); g = g/sum(g);
box5 = ones(1,7)/7;
if enhance
    lum = zeros(1,T); for t=1:T, a = vid.G(1:8:end,1:8:end,t); lum(t) = mean(a(:)); end
    gain = min(6,median(lum)./max(lum,1)); gain(gain<1.5) = 1;   % only dark frames change
else, gain = ones(1,T); end
first = max(1,find(need,1)); prev = smoothFrame(vid.G,first,gain,g);
for t=2:T
    if ~need(t), glob(t) = NaN; continue; end
    if ~need(t-1), prev = smoothFrame(vid.G,t-1,gain,g); end
    cur = smoothFrame(vid.G,t,gain,g);
    It  = cur-prev;  A = abs(It);
    glob(t) = mean(A(:));
    Im = (cur+prev)/2;
    Ix = conv2(Im,[1 0 -1]/2,'same'); Iy = conv2(Im,[1;0;-1]/2,'same');
    Sxx = conv2(box5,box5,Ix.*Ix,'same')+4; Syy = conv2(box5,box5,Iy.*Iy,'same')+4;
    Sxy = conv2(box5,box5,Ix.*Iy,'same');
    Sxt = conv2(box5,box5,Ix.*It,'same');   Syt = conv2(box5,box5,Iy.*It,'same');
    D  = Sxx.*Syy-Sxy.^2;
    thr = cfg.motionThr/2;
    if gain(t)>1, thr = max(thr,4*1.48*median(A(:))); end  % stay above the amplified sensor noise
    on = single(A>thr);
    on = single(conv2(on,ones(3)/9,'same')>0.5);           % remove single noisy pixels
    U  = max(min((-Syy.*Sxt+Sxy.*Syt)./D,6),-6).*on;
    V  = max(min(( Sxy.*Sxt-Sxx.*Syt)./D,6),-6).*on;
    trk.M(:,:,t) = half(min(A,60).*on/60,h2,w2);
    trk.U(:,:,t) = half(U,h2,w2); trk.V(:,:,t) = half(V,h2,w2);
    m = trk.M(:,:,t); energy(t) = sum(m(:));
    prev = cur;
end
% ---- tracking break: sudden change of the whole frame
trk.brk = false(1,T);
for t=2:T
    nb = glob(max(2,t-6):min(T,t+6)); nb = nb(~isnan(nb)); if isempty(nb), continue; end
    trk.brk(t) = glob(t) > cfg.breakRatio*median(nb) && glob(t) > 1.5;
end
trk.M(:,:,trk.brk) = 0; trk.U(:,:,trk.brk) = 0; trk.V(:,:,trk.brk) = 0;
energy(trk.brk) = 0;
% ---- person centre from motion, carried forward when no motion is seen
[X,Y] = meshgrid(1:w2,1:h2);
cx = nan(1,T); cy = cx; bx = nan(T,4);
for t=1:T
    a = max(1,t-3); b = min(T,t+3);
    m = double(sum(trk.M(:,:,a:b),3)); s = sum(m(:));
    if s>3
        cx(t) = sum(m(:).*X(:))/s; cy(t) = sum(m(:).*Y(:))/s;
        c = cumsum(sum(m,1))/s; r = cumsum(sum(m,2))/s;
        x1=find(c>=.03,1); x2=find(c>=.97,1); y1=find(r>=.03,1); y2=find(r>=.97,1);
        bx(t,:) = 2*[x1 y1 x2-x1+1 y2-y1+1];
    end
end
trk.seen = ~isnan(cx);
last = find(trk.seen,1); if isempty(last), last = 1; cx(1)=w2/2; cy(1)=h2/2; bx(1,:)=[1 1 W-2 H-2]; end
for t=1:T
    if isnan(cx(t)), cx(t)=cx(last); cy(t)=cy(last); bx(t,:)=bx(last,:); else, last=t; end
end
trk.cx = cx; trk.cy = cy; trk.box = bx; trk.energy = energy; trk.T = T; trk.fps = vid.fps;
% ---- visibility: 1 = person clearly tracked, 0 = view blocked or person lost
sm = conv(energy,ones(1,5)/5,'same');
if ~enhance, ref = median(sm(sm>0)); if isnan(ref), ref = 1; end, end
trk.ref = ref;
trk.vis = min(1, sm/(0.35*ref+eps));
end

function s = smoothFrame(G,t,gain,g)
% spatial smoothing; dark frames are also averaged over time and brightened
f = G(:,:,t);
if gain(t)>1
    r = max(1,t-1):min(size(G,3),t+1); r = r(gain(r)>1); f = gain(t)*mean(G(:,:,r),3);
end
s = conv2(g,g,f,'same');
end

function b = half(a,h2,w2)
a = a(1:2*h2,1:2*w2);
b = (a(1:2:end,1:2:end)+a(2:2:end,1:2:end)+a(1:2:end,2:2:end)+a(2:2:end,2:2:end))/4;
end
