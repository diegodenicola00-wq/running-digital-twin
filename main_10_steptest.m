%% MAIN_10_STEPTEST  Phase 2: identification of the HR response from the track step tests
%
% Needs main_01_pipeline up to date (test FIT in activities.mat and in data/interim/csv).
% Rules: cfg.step, fixed on 6 Dec 2026 before the first test.
%
%  1. Stages: the 8 consecutive laps lasting 200-280 s (LAP pressed at every change of
%     speed, Auto Lap off). Input u = average speed of each lap [km/h], piecewise
%     constant. Slow and fast stages must alternate.
%  2. Model (hr_step_model): tau*dHR/dt = -HR + a + K*u + d*t, fitted by least squares
%     on the strap HR (1 Hz) over the 8 stages; initial HR = measured HR at stage 1.
%     Outputs: K [bpm per km/h], tau [s], drift d [bpm/min], RMSE, and the steady-state
%     HR at 10 and 13 km/h at the middle of the test.
%  3. Model-free: mean HR and efficiency factor (m/min per beat above rest) in the
%     last 60 s of every stage; mean of the 4 slow and of the 4 fast stages.
%  4. DFA alpha1 (Peng 1995; Rogers 2021) on the RR intervals of the last 120 s of every
%     stage: beats differing > 5 % from the local median of 11 are removed; a window is
%     valid with <= 5 % artifacts. RR time = cumulative sum, rescaled to the length of
%     the recording. alpha1 0.75 ~ first ventilatory threshold.
%
% Outputs: results/step_tests.csv (one row per test), results/step_stages.csv,
%          results/fig14_steptest.png (last test)

clear; clc;
startup_project;
cfg = config();
P = cfg.step;  HRrest = cfg.athlete.HRrest;

S = load(fullfile(cfg.paths.processed, 'activities.mat'), 'A');  A = S.A;

T = [];  ST = [];
for k = 1:numel(P.dates)
    i = find(A.day == P.dates(k));
    if isempty(i)
        fprintf('Step test %d (%s): no run in the data yet.\n', k, datestr(P.dates(k), 'dd-mmm-yyyy'));
        continue
    end
    [~, j] = max(A.dur_min(i));  i = i(j);
    r = A.rec{i};
    t = posixtime(r.t);  t0 = t(1);  t = t - t0;               % [s] from the start
    E = read_fit_extra(fullfile(cfg.paths.csv, char(string(A.file(i)))));

    % ---- 1. stages
    ls = posixtime(E.laps.start) - t0;
    ok = E.laps.dur >= P.lapDur(1) & E.laps.dur <= P.lapDur(2);
    first = [];
    for q = 1:numel(ok) - P.nStages + 1
        if all(ok(q:q + P.nStages - 1)), first = q; break; end
    end
    if ~isempty(first)
        q = first:first + P.nStages - 1;
        sA = ls(q);  sB = ls(q) + E.laps.dur(q);  u = 3.6 * E.laps.v(q);
        how = 'laps';
    elseif ~isnat(P.manualStart(k))
        ms = P.manualStart(k);  ms.TimeZone = cfg.athlete.timezone;
        sA = posixtime(ms) - t0 + (0:P.nStages - 1)' * P.stageDur;  sB = sA + P.stageDur;
        u = nan(P.nStages, 1);
        for q = 1:P.nStages
            m = t >= sA(q) + 30 & t < sB(q);                     % GPS speed, first 30 s dropped
            u(q) = 3.6 * mean(r.speed(m), 'omitnan');
        end
        how = 'manual start';
    else
        warning('Step test %d: 8 laps of 200-280 s not found. Set cfg.step.manualStart(%d).', k, k);
        continue
    end
    slow = u(1:2:end);  fast = u(2:2:end);
    if any(slow >= fast)
        warning('Step test %d: slow and fast stages do not alternate - check the laps.', k);
    end

    % ---- 2. model
    tt = (ceil(sA(1)):floor(sB(end)))';
    hr = interp1(t, r.hr, tt);
    uu = nan(size(tt));
    for q = 1:P.nStages, uu(tt >= sA(q) & tt < sB(q)) = u(q); end
    uu = fillmissing(uu, 'previous');
    good = ~isnan(hr);
    hr0 = mean(hr(1:5), 'omitnan');
    cost = @(p) sum((hr_step_model(p, uu, tt, hr0) - hr).^2 .* good, 'omitnan');
    p0 = [mean(hr, 'omitnan') - 5 * mean(uu); 5; log(30); 0];
    opt = optimset('MaxFunEvals', 4000, 'MaxIter', 4000, 'TolX', 1e-6, 'TolFun', 1e-6);
    p = fminsearch(cost, p0, opt);
    p = fminsearch(cost, p, opt);                                % restart once
    hrm = hr_step_model(p, uu, tt, hr0);
    rmse = sqrt(mean((hrm(good) - hr(good)).^2));
    tMid = (tt(end) - tt(1)) / 2 / 60;
    ss = @(v) p(1) + p(2) * v + p(4) * tMid;

    % ---- 3. model-free and 4. DFA alpha1
    tr = cumsum(E.rr);
    if ~isempty(tr), tr = tr * (t(end) / tr(end)); end
    rrms = 1000 * E.rr;
    good_b = abs(rrms - movmedian(rrms, 11)) <= P.artTol * movmedian(rrms, 11);
    hrS = nan(P.nStages, 1);  efS = hrS;  a1 = hrS;  art = hrS;
    for q = 1:P.nStages
        m = t >= sB(q) - P.hrLast & t < sB(q);
        hrS(q) = mean(r.hr(m), 'omitnan');
        efS(q) = (u(q) * 1000 / 60) / (hrS(q) - HRrest);
        w = tr > sB(q) - P.dfaWin & tr <= sB(q);
        if sum(w) > 50
            art(q) = 1 - mean(good_b(w));
            if art(q) <= P.maxArt, a1(q) = dfa_alpha1(rrms(w & good_b), P.dfaN); end
        end
    end

    R.test = k;  R.date = P.dates(k);  R.file = string(A.file(i));  R.stages = string(how);
    R.vSlow = mean(slow);  R.vFast = mean(fast);
    R.K = p(2);  R.tau = exp(p(3));  R.drift = p(4);  R.rmse = rmse;
    R.hr10 = ss(10);  R.hr13 = ss(13);
    R.hrSlow = mean(hrS(1:2:end));  R.hrFast = mean(hrS(2:2:end));
    R.efSlow = mean(efS(1:2:end));  R.efFast = mean(efS(2:2:end));
    R.a1Slow = mean(a1(1:2:end), 'omitnan');  R.a1Fast = mean(a1(2:2:end), 'omitnan');
    R.nRR = numel(E.rr);  R.rrCover = sum(E.rr) / t(end);
    T = [T; R]; %#ok<AGROW>
    for q = 1:P.nStages
        Q.test = k;  Q.stage = q;  Q.v = u(q);  Q.hrLast = hrS(q);  Q.ef = efS(q);
        Q.alpha1 = a1(q);  Q.artFrac = art(q);
        ST = [ST; Q]; %#ok<AGROW>
    end

    fprintf('\nStep test %d, %s  (stages from %s; RR %d beats, cover %.3f)\n', k, ...
        datestr(P.dates(k), 'dd-mmm-yyyy'), how, R.nRR, R.rrCover);
    fprintf('  stage  v[km/h]  HR last60  EF     alpha1  art%%\n');
    for q = 1:P.nStages
        fprintf('  %d      %5.2f    %5.1f     %.3f  %5.2f   %4.1f\n', q, u(q), hrS(q), efS(q), ...
            a1(q), 100 * art(q));
    end
    fprintf('  model: K = %.2f bpm per km/h, tau = %.0f s, drift = %+.2f bpm/min, RMSE = %.1f bpm\n', ...
        R.K, R.tau, R.drift, R.rmse);
    fprintf('  steady HR at 10 / 13 km/h (mid-test): %.1f / %.1f bpm\n', R.hr10, R.hr13);
    fprintf('  alpha1 slow / fast: %.2f / %.2f  (0.75 ~ first ventilatory threshold)\n', R.a1Slow, R.a1Fast);

    fig14 = figure('Name', 'Step test', 'Position', [100 100 1000 650]);
    subplot(2, 1, 1)
    plot((tt - tt(1)) / 60, hr, 'LineWidth', 1.2); hold on
    plot((tt - tt(1)) / 60, hrm, '--', 'LineWidth', 1.5);
    ylabel('HR [bpm]');  grid on
    yyaxis right;  stairs((tt - tt(1)) / 60, uu, 'LineWidth', 1);  ylabel('speed [km/h]');
    legend({'strap', 'first-order model', 'speed'}, 'Location', 'southeast');
    title(sprintf('Step test %d, %s: K %.2f bpm/(km/h), \\tau %.0f s, drift %+.2f bpm/min', ...
        k, datestr(P.dates(k), 'dd mmm yyyy'), R.K, R.tau, R.drift));
    subplot(2, 1, 2)
    b = bar(1:P.nStages, a1, 0.6);  b.FaceColor = 'flat';
    b.CData(1:2:end, :) = repmat([0.6 0.75 0.9], P.nStages / 2, 1);
    b.CData(2:2:end, :) = repmat([0.9 0.6 0.4], P.nStages / 2, 1);
    yline(P.alphaVT1, '--', 'VT1 (0.75)');
    xlabel('stage (blue: ~10 km/h, orange: ~13 km/h)');  ylabel('DFA \alpha1');  grid on
    exportgraphics(fig14, fullfile(cfg.paths.results, 'fig14_steptest.png'), 'Resolution', 200);
end

if isempty(T), error('No step test in the data yet.'); end
writetable(struct2table(T), fullfile(cfg.paths.results, 'step_tests.csv'));
writetable(struct2table(ST), fullfile(cfg.paths.results, 'step_stages.csv'));
fprintf('\nSaved: results/step_tests.csv, results/step_stages.csv, results/fig14_steptest.png\n');
