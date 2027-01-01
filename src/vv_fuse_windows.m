function [Pf, df, wsum] = vv_fuse_windows(win, P, dis, T, w)
%VV_FUSE_WINDOWS  Turn window probabilities into frame probabilities.
%  Each window votes for its frames; the vote is strongest at its centre.
K = size(P,2); Pf = zeros(T,K); df = zeros(T,1); wsum = zeros(T,1);
if nargin<5, w = ones(size(win,1),1); end
for i=1:size(win,1)
    r = (win(i,1):win(i,2))'; c = mean(win(i,:)); s = numel(r)/4;
    g = w(i)*exp(-(r-c).^2/(2*s^2));
    Pf(r,:) = Pf(r,:)+g*P(i,:); df(r) = df(r)+g*dis(i); wsum(r) = wsum(r)+g;
end
Pf = bsxfun(@rdivide,Pf,max(wsum,eps)); df = df./max(wsum,eps);
none = wsum<=0; Pf(none,:) = 1/K;
end
