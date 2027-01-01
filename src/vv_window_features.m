function [F,Ff] = vv_window_features(trk, win)
%VV_WINDOW_FEATURES  Module 2. Spatiotemporal descriptor of each window.
%  win : N x 2 [first last] frame of each window
%  F   : N x D descriptors     Ff : descriptors of the mirrored windows
%  Parts: motion-energy shape, flow in 4 directions for both halves of the
%  window, periodicity (FFT) of the motion signals, and body travel speed.
N = size(win,1); F = []; Ff = [];
for i=1:N
    [a,b] = oneWindow(trk,win(i,1),win(i,2));
    if i==1, F = zeros(N,numel(a),'single'); Ff = F; end
    F(i,:) = a; Ff(i,:) = b;
end
end

function [f,ff] = oneWindow(trk,a,b)
idx = a:b; n = numel(idx); [h,w,~] = size(trk.M);
ok = trk.seen(idx) & ~trk.brk(idx);
t = (1:n)-(n+1)/2;
% ---- body travel: weighted line fit of the centre
v = 0;
if sum(ok)>5
    tt = t(ok); c = trk.cx(idx(ok)); tt = tt-mean(tt); v = sum(tt.*(c-mean(c)))/sum(tt.^2);
end
v = max(min(v,4),-4);
% ---- accumulate motion after removing the travel
E = zeros(h,w); P = zeros(h,w,8);
sig = zeros(4,n); xs = 1:w; ys = (1:h)';
half = floor(n/2);
for k=1:n
    m = double(trk.M(:,:,idx(k)));
    s = sum(m(:));
    if s==0, continue; end
    u = double(trk.U(:,:,idx(k))); vv = double(trk.V(:,:,idx(k)));
    sig(1,k) = s; sig(2,k) = sum(sum(m.*vv))/s;
    c0 = sum(sum(m,1).*xs)/s; sig(3,k) = sqrt(sum(sum(m,1).*(xs-c0).^2)/s);
    sig(4,k) = sum(sum(m,2).*ys)/s;
    d = round(v*t(k));
    src = max(1,1+d):min(w,w+d); dst = src-d;
    E(:,dst) = E(:,dst)+m(:,src);
    u = u-2*v*(m>0);
    q = 4*(k>half);
    P(:,dst,q+1) = P(:,dst,q+1)+max(u(:,src),0);  P(:,dst,q+2) = P(:,dst,q+2)+max(-u(:,src),0);
    P(:,dst,q+3) = P(:,dst,q+3)+max(vv(:,src),0); P(:,dst,q+4) = P(:,dst,q+4)+max(-vv(:,src),0);
end
S = sum(E(:));
if S<=0
    f = zeros(1,64+8*36+16+9,'single'); ff = f; return;
end
c = cumsum(sum(E,1))/S; r = cumsum(sum(E,2))/S;
x1 = find(c>=.02,1); x2 = find(c>=.98,1); y1 = find(r>=.02,1); y2 = find(r>=.98,1);
Hb = max(y2-y1+1,12); Wb = max(x2-x1+1,4); xc = (x1+x2)/2; yc = (y1+y2)/2;
R = 0.55*max(Hb,Wb);
[xq,yq] = meshgrid(linspace(xc-R,xc+R,24),linspace(yc-R,yc+R,24));
E2 = interp2(E,xq,yq,'linear',0);
Q  = zeros(24,24,8);
for j=1:8, Q(:,:,j) = interp2(P(:,:,j),xq,yq,'linear',0); end
% ---- motion signals over time
spec = zeros(4,4);
for j=1:4
    z = sig(j,:); z(sig(1,:)==0) = mean(z(sig(1,:)>0)); z = z-mean(z);
    m = abs(fft(z,32))/n; spec(j,:) = m(2:5);
end
spec(1,:) = spec(1,:)/(mean(sig(1,:))+1);
gs = [Hb/h, Wb/w, Hb/Wb, log(1+mean(sig(1,:))), std(sig(4,:)), abs(v), abs(v)*n/Hb, mean(sig(2,:)), yc/h];
f  = single([shape(E2)  flow(Q) spec(:)' gs]);
E2 = E2(:,end:-1:1); Q = Q(:,end:-1:1,[2 1 3 4 6 5 7 8]);
ff = single([shape(E2)  flow(Q) spec(:)' gs]);
end

function s = shape(E)
s = pool(E,8); s = sqrt(s(:)'/(sum(s(:))+eps));
end
function s = flow(Q)
s = zeros(36,8);
for j=1:8, q = pool(Q(:,:,j),6); s(:,j) = q(:); end
s = sqrt(s(:)'/(sum(s(:))+eps));
end
function p = pool(A,k)
n = size(A,1)/k;
p = reshape(sum(reshape(A,n,[]),1),k,[]); p = reshape(sum(reshape(p',n,[]),1),k,k)';
end
