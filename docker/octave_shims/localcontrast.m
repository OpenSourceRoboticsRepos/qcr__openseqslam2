function B = localcontrast(A, edgeThreshold, amount)
    % OSRR replication shim (GNU Octave): localcontrast() is a MATLAB Image
    % Processing Toolbox (R2016b+) function with no Octave equivalent. MATLAB
    % documents it as a fast approximation of local Laplacian filtering with
    % edge threshold sigma = edgeThreshold (in [0,1] intensity units) and
    % amount in [-1,1] (1 = maximum local contrast increase). This shim
    % implements the fast local Laplacian filter (Aubry et al. 2014, Paris et al.
    % 2011 remapping, beta = 1 i.e. edges kept) with detail exponent
    % alpha = 1 - amount and Paris' noise smooth-step for tiny details.
    % It is an APPROXIMATION: outputs are not bit-identical to MATLAB's.
    if nargin < 2 || isempty(edgeThreshold), edgeThreshold = 0.4; end
    if nargin < 3 || isempty(amount), amount = 0.5; end
    cls = class(A);
    switch cls
        case 'uint8',  I = double(A) / 255;
        case 'uint16', I = double(A) / 65535;
        otherwise,     I = double(A);
    end
    if amount == 0
        B = A; return;
    end
    if size(I, 3) > 1
        % Process luminance only (as MATLAB does for RGB input)
        L = 0.2989*I(:,:,1) + 0.5870*I(:,:,2) + 0.1140*I(:,:,3);
        Lo = llf(L, edgeThreshold, 1 - amount);
        ratio = Lo ./ max(L, eps);
        O = bsxfun(@times, I, ratio);
    else
        O = llf(I, edgeThreshold, 1 - amount);
    end
    O = min(max(O, 0), 1);
    switch cls
        case 'uint8',  B = uint8(round(O * 255));
        case 'uint16', B = uint16(round(O * 65535));
        otherwise,     B = cast(O, cls);
    end
end

function O = llf(I, sigma, alpha)
    [h, w] = size(I);
    nlev = max(1, floor(log2(min(h, w))));
    G = gaussPyr(I, nlev);
    nInt = 16;
    gam = linspace(min(I(:)), max(I(:)), nInt);
    if gam(end) == gam(1)
        O = I; return;
    end
    step = gam(2) - gam(1);
    Lout = cell(nlev, 1);
    for l = 1:nlev
        Lout{l} = zeros(size(G{l}));
    end
    for j = 1:nInt
        R = remap(I, gam(j), sigma, alpha);
        LR = lapPyr(R, nlev);
        for l = 1:nlev-1
            wgt = max(0, 1 - abs(G{l} - gam(j)) / step);
            Lout{l} = Lout{l} + wgt .* LR{l};
        end
    end
    Lout{nlev} = G{nlev};
    O = collapse(Lout);
end

function R = remap(I, g, sigma, alpha)
    d = I - g; ad = abs(d); sd = sign(d);
    x = ad / sigma;
    % detail: sigma * x^alpha, blended with identity for noise-level details
    tau = smoothstep(0.01, 0.02, ad);
    fd = tau .* (x .^ alpha) + (1 - tau) .* x;
    detail = g + sd .* sigma .* fd;
    edge = g + sd .* ad;  % beta = 1: edges unchanged
    R = detail .* (ad <= sigma) + edge .* (ad > sigma);
end

function y = smoothstep(a, b, x)
    t = min(max((x - a) / (b - a), 0), 1);
    y = t .* t .* (3 - 2 * t);
end

function G = gaussPyr(I, n)
    G = cell(n, 1); G{1} = I;
    for l = 2:n
        G{l} = down(G{l-1});
    end
end

function L = lapPyr(I, n)
    L = cell(n, 1); cur = I;
    for l = 1:n-1
        nxt = down(cur);
        L{l} = cur - up(nxt, size(cur));
        cur = nxt;
    end
    L{n} = cur;
end

function I = collapse(L)
    I = L{end};
    for l = numel(L)-1:-1:1
        I = L{l} + up(I, size(L{l}));
    end
end

function k = kern()
    k = [1 4 6 4 1] / 16;
end

function J = blur(I)
    k = kern();
    P = padarray_sym(I, 2);
    J = conv2(k, k, P, 'valid');
end

function J = down(I)
    J = blur(I);
    J = J(1:2:end, 1:2:end);
end

function J = up(I, sz)
    Z = zeros(sz);
    Z(1:2:end, 1:2:end) = I(1:ceil(sz(1)/2), 1:ceil(sz(2)/2));
    k = kern() * 2;
    P = padarray_sym(Z, 2);
    J = conv2(k, k, P, 'valid');
    % compensate the border weights for odd/even sizes
    W = zeros(sz); W(1:2:end, 1:2:end) = 1;
    Wb = conv2(k, k, padarray_sym(W, 2), 'valid');
    J = J ./ max(Wb, eps);
end

function P = padarray_sym(I, p)
    [h, w] = size(I);
    ri = [p:-1:1, 1:h, h:-1:h-p+1];
    ci = [p:-1:1, 1:w, w:-1:w-p+1];
    ri = min(max(ri, 1), h); ci = min(max(ci, 1), w);
    P = I(ri, ci);
end
