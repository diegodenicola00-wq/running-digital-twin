function [hrm, target] = hr_step_model(p, u, tt, hr0)
%HR_STEP_MODEL  First-order response of the heart rate to the running speed.
%
%   tau * dHR/dt = -HR + a + K*u(t) + d*(t - t0)/60
%
%   p   = [a; K; log(tau); d]: a [bpm], K [bpm per km/h], tau [s], d [bpm/min] (drift)
%   u   speed input [km/h], one value per second (column)
%   tt  time [s] (column, 1-s steps), hr0 initial HR [bpm]
%   Exact discretisation for a piecewise-constant input over 1 s.

tau = exp(p(3));
g = 1 - exp(-1 / tau);
target = p(1) + p(2) * u + p(4) * (tt - tt(1)) / 60;
hrm = zeros(size(u));
x = hr0;
for k = 1:numel(u)
    hrm(k) = x;
    x = x + g * (target(k) - x);
end
end
