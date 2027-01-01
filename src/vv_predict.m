function [P, dis] = vv_predict(model, F)
%VV_PREDICT  Calibrated class probabilities of the ensemble for each window.
%  P   : N x K mean probability      dis : N x 1 disagreement of the members (0..1)
K = numel(model.net(1).b2); E = numel(model.net); N = size(F,1);
A = zeros(N,K,E); F = double(F);
for e=1:E
    n = model.net(e);
    x = max(min(bsxfun(@rdivide,bsxfun(@minus,F,n.mu),n.sd),5),-5);
    o = bsxfun(@plus,max(bsxfun(@plus,x*n.W1,n.b1),0)*n.W2,n.b2)/model.temp;
    q = exp(bsxfun(@minus,o,max(o,[],2)));
    A(:,:,e) = bsxfun(@rdivide,q,sum(q,2));
end
P = mean(A,3);
Hm = -sum(P.*log(P+eps),2);  Hi = mean(-sum(A.*log(A+eps),2),3);
dis = max(0,Hm-Hi)/log(K);     % Jensen-Shannon disagreement
end
