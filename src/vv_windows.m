function win = vv_windows(T, lens, stride)
%VV_WINDOWS  List of [first last] windows that cover frames 1..T.
win = zeros(0,2);
for L = lens(:)'
    L = min(L,T);
    s = unique([1:stride:T-L+1, T-L+1])';
    win = [win; s, s+L-1];  %#ok<AGROW>
end
win = unique(win,'rows');
end
