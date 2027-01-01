function vid = vv_read_video(file, cfg)
%VV_READ_VIDEO  Module 1. Read a video and return grey frames of fixed height.
%  vid.G   : H x W x T single grey frames      vid.fps : frame rate
%  vid.rgb : H x W x 3 x T uint8 frames (for display only)
if ~exist(file,'file'), error('VeritasVision:noFile','Video not found: %s',file); end
v = VideoReader(file);
fps = v.FrameRate;  T = 0;
G = zeros(0,0,0,'single'); rgb = zeros(0,0,0,0,'uint8');
cap = max(32, ceil(v.Duration*fps)+5);
while hasFrame(v)
    f = readFrame(v);
    if size(f,3)==1, f = repmat(f,[1 1 3]); end
    if size(f,1)~=cfg.height, f = resizeFrame(f,cfg.height); end
    T = T+1;
    if T==1
        G   = zeros(size(f,1),size(f,2),cap,'single');
        rgb = zeros(size(f,1),size(f,2),3,cap,'uint8');
    end
    rgb(:,:,:,T) = f;
    f = single(f);
    G(:,:,T) = 0.299*f(:,:,1)+0.587*f(:,:,2)+0.114*f(:,:,3);
end
if T<cfg.baseLen
    error('VeritasVision:short','The video needs at least %d frames.',cfg.baseLen);
end
vid.G = G(:,:,1:T); vid.rgb = rgb(:,:,:,1:T);
vid.fps = fps; vid.T = T; vid.file = file;
end

function g = resizeFrame(f,h)
% bilinear resize with area smoothing (no toolbox needed)
s = h/size(f,1); w = round(size(f,2)*s);
k = max(1,round(1/s)); ker = ones(k)/k^2;
[xq,yq] = meshgrid(linspace(1,size(f,2),w),linspace(1,size(f,1),h));
g = zeros(h,w,3,'uint8');
for c=1:3
    g(:,:,c) = uint8(interp2(conv2(double(f(:,:,c)),ker,'same'),xq,yq,'linear'));
end
end
