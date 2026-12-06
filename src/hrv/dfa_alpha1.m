function a1 = dfa_alpha1(rr, nRange)
%DFA_ALPHA1  Short-term scaling exponent of detrended fluctuation analysis.
%
%   a1 = dfa_alpha1(rr, nRange)   rr: RR intervals (any unit), nRange = [4 16] beats
%
%   Peng et al. (1995): the RR series is integrated, cut into non-overlapping boxes
%   of n beats, a straight line is removed in each box, F(n) = rms of what is left.
%   alpha1 = slope of log F(n) vs log n for n in nRange.
%   Exercise use (Rogers et al. 2021): alpha1 ~ 0.75 at the first ventilatory threshold.

x = rr(:) - mean(rr);
y = cumsum(x);
ns = nRange(1):nRange(2);
F = nan(size(ns));
for q = 1:numel(ns)
    n = ns(q);  m = floor(numel(y) / n);
    if m < 2, continue; end
    t = (1:n)';  r = zeros(m, 1);
    for b = 1:m
        seg = y((b-1)*n + (1:n));
        p = [t ones(n, 1)] \ seg;
        r(b) = mean((seg - [t ones(n, 1)] * p).^2);
    end
    F(q) = sqrt(mean(r));
end
ok = ~isnan(F);
if sum(ok) < 3, a1 = NaN; return; end
p = polyfit(log(ns(ok)), log(F(ok)), 1);
a1 = p(1);
end
