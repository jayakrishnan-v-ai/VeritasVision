function net = vv_train_net(X, y, cfg, seed)
%VV_TRAIN_NET  Module 2. Two-layer network trained with Adam (no toolbox).
%  Hidden ReLU layer with dropout, softmax output, class-balanced loss.
randn('state',seed); rand('state',seed);   %#ok<RAND>
X = double(X); [N,D] = size(X); K = cfg.nClass; Hn = cfg.hidden;
net.mu = mean(X,1); net.sd = std(X,0,1)+0.02;
X = bsxfun(@rdivide,bsxfun(@minus,X,net.mu),net.sd);
X = max(min(X,5),-5);
cnt = accumarray(y(:),1,[K 1]); cw = N./(K*max(cnt,1));
p{1} = randn(D,Hn)*sqrt(2/D)*0.5; p{2} = zeros(1,Hn);
p{3} = randn(Hn,K)*sqrt(1/Hn);    p{4} = zeros(1,K);
m = cell(1,4); s = m; for j=1:4, m{j}=0*p{j}; s{j}=m{j}; end
it = 0; keep = 1-cfg.dropout;
for ep=1:cfg.epochs
    ord = randperm(N); lr = cfg.lr*0.5*(1+cos(pi*(ep-1)/cfg.epochs));
    for b=1:cfg.batch:N-1
        id = ord(b:min(N,b+cfg.batch-1)); n = numel(id); it = it+1;
        x  = X(id,:).*(rand(n,D)<0.8)/0.8;
        h  = max(bsxfun(@plus,x*p{1},p{2}),0); dm = (rand(n,Hn)<keep)/keep; hd = h.*dm;
        o  = bsxfun(@plus,hd*p{3},p{4});
        q  = exp(bsxfun(@minus,o,max(o,[],2))); q = bsxfun(@rdivide,q,sum(q,2));
        tg = full(sparse(1:n,y(id),1,n,K))*0.95+0.05/K;
        e  = bsxfun(@times,q-tg,cw(y(id)))/n;
        eh = (e*p{3}').*dm.*(h>0);
        g  = {x'*eh, sum(eh,1), hd'*e, sum(e,1)};
        for j=1:4
            m{j} = 0.9*m{j}+0.1*g{j}; s{j} = 0.999*s{j}+0.001*g{j}.^2;
            st = lr*(m{j}/(1-0.9^it))./(sqrt(s{j}/(1-0.999^it))+1e-8);
            p{j} = p{j}-st;
            if j==1 || j==3, p{j} = p{j}*(1-lr*cfg.weightDecay*10); end
        end
    end
end
net.W1 = p{1}; net.b1 = p{2}; net.W2 = p{3}; net.b2 = p{4};
end
