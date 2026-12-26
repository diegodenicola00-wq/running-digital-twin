# Results log

Running notes on intermediate results. Newest entries at the bottom.
Each entry: date, what was run, what came out, what it means.

---

## 2026-10-19 — Pipeline test on 4 activities

**Run:** `main_01_pipeline` on 4 manually exported FIT files
(Garmin Connect → Export Original). Full account export still pending.

### Pipeline validation

Duration, distance and average HR computed from the 1 Hz records match the
Garmin Connect activity summaries (e.g. race: 40:58, 10.01 km, 188 bpm;
long run: 90:40, 17.01 km, 151 bpm). No activity flagged for optical-HR
dropouts (all >90% usable HR).

### Training load: Banister TRIMP vs Garmin Training Load

| Date | Session | Duration [min] | Avg HR [bpm] | TRIMP | Garmin load | Garmin / TRIMP |
|---|---|---|---|---|---|---|
| 2026-10-13 | Easy run 9 km | 53.4 | 145 | 77.8 | 79.8 | 1.0 |
| 2026-10-18 | Long run 17 km | 90.7 | 151 | 152.7 | 152.9 | 1.0 |
| 2026-10-15 | 4×1 km intervals | 53.0 | 149 | 88.2 | 168.5 | 1.9 |
| 2026-09-27 | 10 km race (Polimi Run) | 41.0 | 188 | 142.0 | 374.8 | 2.6 |

TRIMP: Banister (1991), integrated second by second, HRrest = 45, HRmax = 200, male coefficients.
Garmin load: `activityTrainingLoad` from Garmin Connect (EPOC-based, Firstbeat).

**Observations**

- Below threshold the two metrics agree almost exactly (partly a scale coincidence).
- Above threshold they diverge, and the ratio grows with intensity:
  Garmin weighs high-intensity work much more steeply than TRIMP's exponential.
- Intervals vs long run: almost the same average HR (149 vs 151), but Garmin gives
  the intervals ~2× more load per minute, because it sees the zone-4 peaks.
  Average HR hides the session structure.

**Implication for the model**

The choice of input w[k] is a modelling hypothesis, not a given. With TRIMP the
race weighs like a long run; with Garmin load it weighs ~2.5 long runs.
→ Phase 3: identify the Banister model with both inputs and compare
  predictive performance (controlled comparison).

**Caveat:** 4 sessions only. Repeat on the full dataset (scatter plot TRIMP vs
Garmin load, coloured by intensity) when the Garmin export arrives.

---

## 2026-10-20 — Full Garmin export, Step 1 on complete data

**Run:** `main_01_pipeline` on the full account export (20,413 FIT files).
Header screening (`fit_file_info.m`): 569 activity files in total, 108 from
01-Mar-2026; 90 runs between 2026-03-08 and 2026-10-18.

**Data issues found and fixed**
- 4 activities counted twice (manual "Export Original" + account export, different
  file names, identical content) → deduplication by start time; manual copies removed.
- Activity CSVs of ~3 KB (no records, e.g. manual entries) are discarded (<60 samples).

**August 2026: intentional training break (athlete's note)**
- 1–16 Aug: holiday, running stopped on purpose (yearly ~2-week summer break).
  One unstructured "for fun" run in that window.
- These are TRUE zeros of the input w[k], not missing data.
- Modelling value: a natural step-down experiment. With no load, fitness and
  fatigue decay freely → direct information on tau1 / tau2 (detraining),
  rarely observable during normal training.

**Data window extended backwards**
- Running before March 2026 was unstructured but is still training load.
- `cfg.dates.dataStart` moved to 2025-11-01 (burn-in of the states);
  `cfg.dates.idStart` = 2026-03-01 (earliest date usable for identification).

**Re-run after dedup + burn-in from Nov 2025 (same day)**
- 565 activity files in total (569 − 4 manual duplicates), 167 from 2025-11-01;
  **114 runs** between 2025-11-01 and 2026-10-18. Duplicates gone (race day back to TRIMP ≈ 142).
- Figure `results/fig01_daily_load.png`, fixed-parameter proxies (tau = 42 d / 7 d):
  - fitness proxy: ~0 (Nov 2025, burn-in) → ~15 (Mar) → peak ~39 (mid-July)
    → drop during the August break (~24) → ~36 now;
  - three natural "load-off" periods visible: late Dec 2025, late Feb / early Mar 2026,
    1–16 Aug 2026. Each one is a free-decay segment useful for identifying tau1, tau2.
- Cause of the breaks (athlete's note, 2026-10-20): all three (late Dec, late Feb/early Mar,
  August) were INTENTIONAL rest periods, no illness or injury. They are clean zero-input
  segments: performance changes there can be attributed to the load alone.
- These curves use literature time constants; NOT the identified model (Step 3).

**Step 1 closed.**

---

## 2026-10-20 — Devices and sensor consistency

- Garmin Vivoactive 4S until 2025-11-02; Garmin Instinct 2 Solar from 2025-11-03.
  Never used a chest strap: HR is always wrist optical.
- Consequence: the whole dataset from 2025-11-03 comes from ONE device →
  no artificial jumps from a sensor change in HR, pace, cadence or power.
  Only the run(s) on 1–2 Nov 2025 (burn-in window) come from the old watch: negligible.
  If the data window is ever extended before Nov 2025, the device change must be handled.
- Wrist optical HR caveats: lag at the start of hard efforts, possible cadence lock,
  less reliable in short intervals. Steady easy runs are where it is most reliable
  → design choice for Step 2: build the performance index from steady easy runs.
- Stored in `config.m` as `cfg.device.change`.

---

## 2026-10-21 — Step 2, first run: aerobic efficiency index (EF)

**Method:** EF = grade-adjusted speed [m/min] / (HR − HRrest) → metres per net beat.
GAP via Minetti et al. (2002); window 10–45 min; 30 s smoothing; selection: CV ≤ 0.10,
steady share ≥ 0.80, HR reserve ≤ 0.75. Thresholds chosen on a 19-run Python prototype.

**Numbers:** 114 runs → 108 with a valid window → **57 selected** (easy + steady).
Excluded: 6 too short, 44 unsteady, 7 too intense.
Noise estimate from 22 pairs ≤ 3 days apart: **σ = 0.062 m/beat (3.9 % of mean EF)**.

**What the EF series shows (5-run running median)**
- Nov 2025 ~1.50 → Dec ~1.62 → Jan–Feb ~1.49 → Mar ~1.54 → May peak ~1.66
  → June–July DOWN to ~1.55 → Sep peak ~1.71 → Oct ~1.62.
- Range of the median ≈ ±7 % around the mean; noise ≈ 4 % per run → modest SNR.

**Interpretation (open)**
1. *Summer dip*: in June–July EF falls while the fitness proxy keeps rising (peak ~40).
   Two candidate causes, both seasonal and therefore confounded:
   - heat: higher HR at the same speed (thermoregulation, cardiovascular drift);
   - accumulated fatigue: the fatigue proxy is at its maximum in July.
2. *September peak right after the August break*: NOT necessarily in contradiction with
   the model. Banister predicts p = k1·x1 − k2·x2: after a rest the fatigue is gone while
   part of the fitness remains → performance can rise (taper / supercompensation).
   EF must be compared with k1·x1 − k2·x2, not with fitness alone → Step 3.
3. The watch records no temperature in the FIT records (checked: no `temperature`
   field) → a temperature correction needs external weather data.

**Next candidate actions**
- Temperature covariate from historical weather (Milan, hourly) → EF corrected for heat.
- Threshold sensitivity (e.g. maxCV 0.10 vs 0.12): many urban easy runs may be
  "unsteady" only because of traffic-light stops.
- External sanity check: Garmin VO2max estimates from the export
  (DI-Connect-Fitness, summarizedActivities JSON).

---

## 2026-10-21 — Step 2: place and weather (Open-Meteo / ERA5)

**Athlete's note:** runs from 3 Jul to 12 Sep 2026 (and other periods of the year) in
L'Aquila: ~600–720 m a.s.l., hilly. Summer heat perceived as hard.

**Data:** start GPS position of every run → place: Milano 72, L'Aquila 39, other 1
(southern Greece), no GPS 2 (treadmill). Hourly temperature, humidity and apparent
temperature at the place and mid-time of every run (Open-Meteo archive, ERA5).

**Results (first run)**
- Heat effect (EF residual vs 9-run running median, regressed on air temperature):
  **−0.0000 m/beat per °C, SE 0.0010, n = 55** → no detectable day-to-day effect.
  A plausible physiological effect (~0.004–0.008 m/beat per °C, i.e. a few bpm more
  between cool and hot days) would be 4–8 SE away: the data do NOT support it at the
  day-to-day scale. Same result with apparent temperature.
- Place after the temperature term: L'Aquila +0.021 (n = 10), Milano −0.005 (n = 45)
  m/beat → no penalty for altitude/terrain (GAP correction works); not significant
  (SE ≈ 0.02).
- Only 10 of 39 L'Aquila runs pass the selection (hills raise the CV).

**Two problems found in the first version, fixed**
- The 2 treadmill runs (no GPS: speed from the wrist accelerometer) were in the
  selection: very likely the two low outliers in Jan–Feb (EF ≈ 1.36). Now excluded.
- Raw vs corrected noise were computed on DIFFERENT pairs (NaN weather removed some):
  σ 0.062 → 0.046 was an artefact, not an effect of the correction. Now same pairs.

**Interpretation**
- Day-to-day temperature does not explain the June–July EF dip. Remaining candidates:
  accumulated fatigue (what Banister's k2·x2 term models) or a slow seasonal effect
  (heat acclimatisation) that the running-median method cannot separate from fitness.
- Method limitation: the running median absorbs slow seasonal effects; points at the
  centre of the window get residual exactly 0. The rigorous test is in Step 3:
  estimate Banister parameters and a temperature coefficient JOINTLY.

**Added:** treadmill exclusion; sensitivity of the selection to maxCV (0.08–0.15).

**Re-run with treadmill runs excluded (same day)**
- 55 runs selected (2 treadmill runs removed).
- Noise on the same 21 pairs ≤ 3 days: **σ = 0.046 m/beat (2.9 % of mean EF)**, raw and
  temperature-corrected identical (slope ≈ 0). The earlier 3.9 % was inflated by the
  two treadmill runs.
- Signal (range of the running median ≈ ±7 %) vs noise 2.9 % per run → usable for Step 3.
- maxCV sensitivity: 0.10 / 0.12 / 0.15 → 55 / 55 / 56 runs (flat region → robust);
  0.08 → 42. The CV threshold is NOT the binding constraint: the "unsteady" exclusions
  come from the steady-share criterion (minSteady = 0.80).
- Open: summer (Jul–Sep, L'Aquila) is poorly covered (10 of 39 L'Aquila runs selected),
  and that is exactly where the August break response lives → check minSteady
  sensitivity (0.6 / 0.7 / 0.8) and why L'Aquila runs are excluded.

**Steady-share sensitivity and final choice (same day)**

| minSteady | selected | L'Aquila | Jul–Sep | σ (21 pairs ≤ 3 d) |
|---|---|---|---|---|
| 0.60 | 57 | 12 | 10 | 0.046 |
| 0.70 | 57 | 12 | 10 | 0.046 |
| 0.80 | 55 | 10 | 9 | 0.046 |

- L'Aquila runs excluded (26, criteria overlap): CV > max 22, steady share < min 24,
  too intense 10. Hilly runs fail several criteria at once: on climbs HR rises above the
  easy cap and GAP fluctuates. Relaxing one threshold recovers only 2 runs.
- Root cause: HR responds to a change of effort with a lag (~tens of seconds), GAP changes
  instantly → on rolling terrain a "steady effort" looks unsteady sample by sample.
  → idea for later: per-run dynamic model HR(t) = HR0 + G·[first-order lag]·GAP(t),
  EF ≈ 1/G (see notes/ideas_after_race.md).
- **Choice: minSteady = 0.70** (middle of the flat region, same noise, +2 runs).

**Step 2 closed.** Output for Step 3: `data/processed/performance.mat`, table P
(57 easy steady runs: day, EF, temperature, place, altitude), σ = 0.046 m/beat (2.9 %).
Temperature kept as a covariate to be re-tested jointly with the Banister model.

---

## 2026-10-25 — Step 3, session 1: first identification (Python prototype)

**Data:** daily TRIMP from 2025-11-01 (burn-in), EF of the 57 selected runs;
identification on the 43 measurements from 2026-03-01.
**Method:** variable projection — grid over tau1 (5–150 d) and tau2 (1–40 d), for each
pair the gains (p0, k1, k2) by linear least squares; global minimum of the RSS.

**Results: the fitness–fatigue model does NOT explain the EF series**
- Best fit at the edges of the grid (tau1 = 150 d, tau2 = 2.5 d), k2 < 0 (unphysical);
  RMSE 0.057 vs 0.060 of a constant model; R2 = 0.09.
- 95 % confidence region covers the whole grid (tau1 5–150, tau2 1–40): parameters
  not identifiable at all.
- AIC: constant model (−240.4) ≥ fitness-only (−239.4) > full Banister (−236.3).
- With non-negative gains: R2 = 0.08 (Mar+), 0.26 using all data from Nov (only a slow
  trend, tau at the upper bound).
- Literature time constants (42 / 7 d), gains fitted: R2 = 0.06 (Mar+), fitness and
  fatigue terms not significant (t = 0.1 and −0.8).
- Validation (fit Mar–16 Aug, predict 17 Aug–18 Oct, 14 points): RMSE 0.067 vs 0.067
  of the training mean → no predictive skill.

**Why (diagnosis)**
- Signal-to-noise: from March the EF varies with std 0.060; measurement noise 0.046
  → true signal std ≈ 0.038 (≈ 2.4 %), i.e. SNR ≈ 1 per run, with 43 runs and
  5 parameters.
- The variation that exists is mostly SEASONAL: monthly mean EF is low in winter
  (Jan 1.42, Feb 1.52, ~8–10 °C), high in spring/autumn (1.62–1.67), lower in June (1.58, 29 °C).
  EF vs raw temperature: quadratic, R2 = 0.34 (all data), vertex ≈ 23 °C;
  t-stats ≈ 4–5. But the day-to-day analysis (Step 2) found NO temperature effect →
  the seasonal correlation is confounded with season / fitness, not a proven causal effect.
- EF (submaximal efficiency) may simply be weakly sensitive to short-term fatigue,
  which in Banister's original work is measured on maximal performance.

**Status:** open decision on how to proceed (better output measure, fixed time
constants with priors, or different performance metric). See next entry.

---

## 2026-10-25 — Step 3, session 1b: dynamic HR index on ALL runs (Python prototype)

**Idea:** instead of selecting steady runs, model HR as the first-order response to
grade-adjusted speed: HR(t) = c_run + G·[1/(T s+1)]·v_GAP(t) + d·t.
G, T, d shared by all runs (same physiology), offset c_run per run → HR predicted at
3.0 m/s (10.8 km/h) at minute 20 → "dynamic EF" = 180 / (HR_ref − HRrest).

**Data:** per-second export of all runs (`data/processed/runs_1hz.csv`), 114 runs;
excluded 2 treadmill runs and 2 near-maximal runs (mean HR ≥ 175: races).

**Pooled HR model (109 runs):** T = 80 s, G = 21.9 bpm per m/s (≈ 6 bpm per km/h),
drift 12.8 bpm/h, RMSE 7.3 bpm (easy runs 3–5 bpm, intervals 9–16 bpm).
A free model per run is NOT identifiable on easy runs (narrow speed range → G, T at bounds).

**Dynamic EF:** 109 runs (vs 57), summer covered (Jul 11 runs, Aug 7, Sep 11).
Noise from 89 pairs ≤ 3 days: σ = 0.077 (4.7 %) vs 2.9 % of the steady-run EF;
total std 0.087 → signal std ≈ 0.040 (similar to the steady EF).

**Banister identification on the dynamic EF:** again NOT identifiable.
- Mar+ (81 days): R2 = 0.11, best tau1 = 18, tau2 = 17.5, both gains NEGATIVE;
  95 % region = whole grid. AIC full −399.1 vs constant −397.9 (no real gain).
- Validation (fit Mar–16 Aug, predict 17 Aug–18 Oct): RMSE 0.104 vs 0.087 of the
  training mean → WORSE than a constant.

**Key finding: the fatigue term has the WRONG sign, consistently**
With literature time constants fixed, t-statistics of the two states:

| series | tau | window | t(fitness) | t(fatigue state; + = raises EF) |
|---|---|---|---|---|
| steady EF (57) | 42/7 | all / Mar+ | +2.1 / +0.1 | +0.4 / +0.8 |
| dynamic EF (107 days) | 42/7 | all / Mar+ | +0.1 / −0.6 | **+2.8 / +2.2** |
| dynamic EF | 42/3 , 60/10 | all | +1.1 , +0.1 | **+2.6 , +2.7** |

Recent training load RAISES the HR-based efficiency: after heavy training, HR at a
given speed is LOWER. This is consistent with the literature on over-reaching:
Bosquet et al. (2008, BJSM 42(9)) — submaximal HR decreases slightly with
over-reaching (1–6 bpm with > 2 weeks of overload), within day-to-day variability.
→ An HR-based submaximal index confounds fatigue with fitness: both lower the HR
at a given speed. It cannot serve as the output p[k] of Banister's model, whose
fatigue term assumes that fatigue LOWERS performance (measured on maximal efforts).

**Conclusion of Step 3 so far:** with HR-based performance measures from training,
the fitness–fatigue model is not identifiable on these data, and the reason is
structural (measurement confound), not only noise. Decision on how to continue: next entry.

---

## 2026-10-25 — Decision: Plan B + race anchor

Athlete's choice: Plan B + race. Only one race in the period (10 km, 27 Sep 2026, 40:59).

**What changes**
- Time constants fixed from the literature (tau1 = 42 d, tau2 = 7 d); the non-identifiability
  is a RESULT of the report (Section 6), with its diagnosis (SNR + fatigue/HR confound).
- State estimation (Step 4): Banister dynamics with literature tau as the process model;
  the dynamic EF can still be used as a measurement, with an EMPIRICAL measurement
  equation (fatigue raises EF, as found above), identified with tau fixed.
- Planning (Step 5): MPC on the literature model (form = fitness − fatigue).
- Race prediction: anchored on the 10 km race. Riegel equivalent (T2 = T1·(d2/d1)^e):
  e = 1.04 / 1.06 / 1.08 → 1:29:05 / 1:30:25 / 1:31:47 (4:13 / 4:17 / 4:21 per km).
  The model only contributes the RELATIVE change of form between 27 Sep and 22 Nov,
  bounded by the taper effect reported in the literature (Mujika & Padilla 2003).

**Limits to state clearly:** one race = one anchor → the absolute gains k1, k2 cannot be
estimated; the prediction is a calibrated extrapolation, not an identified model.

---

## 2026-10-26 — Step 4: Kalman filter (main_04_kalman.m)

**Model.** State z = [x1 fitness; x2 fatigue; b aerobic baseline], tau1 = 42 d, tau2 = 7 d
(literature, Step 3 decision), b random walk. Measurement: dynamic EF of the day
(mean if two runs) = b + c1*x1 + c2*x2 + v, c1 = 0 (fitness not observable, Step 3),
R = sigma^2 / n_runs with sigma = 0.078 from pairs of close runs (independent of the filter).
Process noise: random walk qb on b, relative TRIMP error rho on x1, x2.

**Tuning.** c2, qb, rho by maximum likelihood of the innovations on 1 Mar – 16 Aug
(grid 13 x 8 x 4). Best: c2 = 4e-4 m/beat per TRIMP, qb = 5e-5 (m/beat)^2/day, rho = 0.
Log-lik 58.6 vs 57.0 without the fatigue term (difference 1.6 < 1.92):
c2 = 0 is inside the 95% likelihood-ratio interval (about 0 – 8e-4) → the fatigue effect
helps the prediction but is NOT significant at 5% on the training data alone.
rho = 0: the measurements carry no information on load errors → x1, x2 are the open-loop
Banister states (zero variance after the burn-in).

**Validation** (one-step-ahead prediction, 25 days from 17 Aug, never seen by the tuning):

| predictor | RMSE [m/beat] |
|---|---|
| Kalman, with fatigue | **0.0726** |
| Kalman, no fatigue term | 0.0782 |
| mean of last 7 measurements | 0.0773 |
| mean of training | 0.0871 |
| last value | 0.1077 |

−17 % vs the training mean, −6 % vs the best simple predictor.
Consistency: normalized innovations from 1 Mar std 0.98, lag-1 autocorrelation −0.14
(|.| < 0.22), mean NIS on validation 0.74 → filter consistent, noise levels plausible.
Small bias on validation: mean normalized innovation +0.32 (17/25 positive, std error 0.20):
the random-walk baseline lags behind a steadily improving athlete (no trend in the model).
Possible extension: local linear trend on b (one more state).

**Observability.** O = [C; CA; CA^2], rank 2 of 3 (singular values 1.73, 7e-5, 0):
x1 unobservable, as expected with c1 = 0.

**State on 21 Oct 2026:** x1 = 1526, x2 = 275 TRIMP (fatigue effect on EF +0.110),
baseline b = 1.617 ± 0.031 m/beat, from 1.514 on 17 Aug (+6.8 %): first measurable effect
of the structured plan, net of fatigue.

**Use for Step 5.** The MPC starts from (x1, x2) of the filter (= open-loop states) and
optimises the literature performance model; b is a monitoring output (is the aerobic base
still improving during the taper?), not a performance prediction.

---

## 2026-10-30 — Step 5: taper planning, MPC (main_05_taper.m)

Data updated with the runs of 20, 22, 25, 27, 29 Oct (manual FIT exports). Plan from
Fri 30 Oct to Sat 21 Nov (23 days), race Sun 22 Nov.

**Problem.** Decision: TRIMP of every session on the usual days (Tue easy, Thu quality,
Sun long). Objective: race-day performance p = k1*x1 − k2*x2, literature model
(tau1 = 42 d; nominal k2/k1 = 2, tau2 = 7 d). p is LINEAR in the future loads
(influence curves, Fitz-Clarke et al. 1991) → linear program (linprog).
Constraints from the athlete's own last weeks (no new records before a race):
session ≤ max of the same session in the last 8 weeks (long 187, easy 89, quality 125),
session ≥ 50 % of usual (long 151, easy 76, quality 88), Mon–Sun week ≤ 386
(max of the last 12 weeks).

**Robust plan.** The fatigue parameters are not identifiable (Step 3): 9 scenarios
k2/k1 ∈ {1.5, 2, 3} × tau2 ∈ {5, 7, 10} d. Robust plan = max over w of the WORST CASE of
p_s(w)/p_s* (p_s*: best achievable in scenario s), epigraph LP.

| | worst case | nominal scenario |
|---|---|---|
| usual training (no taper) | 70.8 % | 93.0 % |
| nominal plan | 82.2 % | 100 % |
| **robust plan** | **95.1 %** | 99.0 % |

Optimal taper length (last full session → race) depends strongly on the scenario:
4 days (weak, fast fatigue) to 16 days (k2/k1 = 3, tau2 = 10 d). Nominal: 6 days.
The robust plan starts the taper on Thu 12 Nov (≈ 10 days, in line with the 8–14 days
of the taper literature). Cost of 1 % in the nominal scenario buys 13 points in the worst.

Robust plan of 30 Oct (TRIMP / km at the usual intensity of the session):
Sun 1 Nov long 171 / 17.5 · Tue 3 easy 89 / 10.2 · Thu 5 quality 125 / 14.2 ·
Sun 8 long 171 / 17.5 · Tue 10 easy 89 / 10.2 · Thu 12 quality 81 / 9.2 ·
Sun 15 long 75 / 7.7 · Tue 17 easy 38 / 4.3 · Thu 19 quality 44 / 5.0.
Weeks: 386 / 245 / 82 (usual ≈ 315).

Variants (mirror in Python): long run of 15 Nov at ~12 km (115 TRIMP): nominal 99.1 %,
worst case 90.8 %; at ~14 km: worst 88.6 %. The model has no notion of specific endurance:
the athlete may trade some worst-case margin for a longer last long run.

**Closed loop** (100 Monte Carlo runs, ±15 % execution error, 10 % skipped sessions;
re-planning every 7 days vs following the first plan):
open loop worst case 91.4 ± 3.5 %, MPC 90.9 ± 3.5 %; nominal 96.7 vs 96.8 %;
weeks over the cap 0.71 both; MPC better in 55 % of the runs.
→ Re-planning brings NO measurable benefit here, and the reason is structural: the model is
linear, the "state" (past load) is known exactly, and the plan sits on active constraints,
so a lost session cannot be recovered and an overrun cannot be undone. Execution errors cost
about 4 points in the worst case whatever the strategy. The value of re-planning is practical
(a consistent plan after a real deviation, e.g. illness), not statistical.

Figures: fig08_taper (load and predicted p), fig09_robust (performance per scenario).
Plan saved in results/taper_plan_20261030.csv; re-plan on 1, 8, 15 Nov with new runs.

### 2026-10-30 (later) — Athlete's choice: last long run 12 km

The model has no notion of specific endurance and proposes 7.7 km on Sun 15 Nov.
Choice: fix that session at 12 km (cfg.mpc.fixedDays / fixedKm; lb = ub in the LP).
Re-optimised robust plan: Thu 12 Nov quality 53 TRIMP / 6 km (was 81 / 9.2), Sun 15 long
117 / 12; all other sessions unchanged. Weeks: 386 / 259 / 82.
Percentages are now relative to the best achievable WITH the fixed session (worst case:
robust 96.6 %, nominal 92.2 %, usual 74.1 %). Cost of the choice w.r.t. the unconstrained
robust plan: none in the nominal scenario, about 4 points in the worst one (90.8 vs 95.1 %).
Closed loop: open loop 92.6 ± 3.7 %, MPC 92.5 ± 3.6 % (54 %) → same conclusion as above.
**Plan to follow from 30 Oct:** results/taper_plan_20261030.csv.

---

## 2026-11-01 — Athlete's own plan; Step 6 prediction method (pre-registered)

**Athlete's plan.** The athlete follows his own programme (results/athlete_plan.csv),
adapted day by day; the MPC is decision support. Long run moved to Sat 31 Oct: 20 km,
217 TRIMP (estimated 187 from km: the per-km rates of the plan file are ~15 % low on
hilly runs). Sun 1 Nov fixed at 0 km in config. Model evaluation of the athlete's plan
(estimated TRIMP): nominal ≈ 93 %, worst case ≈ 79 % of the best achievable, vs robust
MPC plan 98.6 / 96.7 %. Reason: light week 2–8 Nov (248) and heaviest week 9–15 Nov (417)
at 7–13 days from the race. Variants tried: none changes the picture by > 2 points.
The model ignores specificity (half-marathon-pace work): not a reason to change the plan.

**Prediction method (fixed today, main_06_prediction.m, cfg.pred):**
T_half = T_10k · (21.0975/10)^e / (1 + g)
- anchor 10 km 27 Sep 2026, 40:59; e uniform in [1.04, 1.08], central 1.06 (Riegel 1981);
- g = relative change of the Kalman aerobic baseline b from 27 Sep to the last run, by a
  fixed-point smoother (state augmented with a frozen copy of b on 27 Sep: exact
  covariance of the difference with a plain Kalman filter);
- 80 % interval = 10th–90th percentile, Monte Carlo over e and g;
- taper freshness reported by the Banister model (9 scenarios) but NOT used in the number.

**Provisional run (data to 31 Oct):** g = −1.3 % ± 2.1 % (b 1.593 → 1.572);
central 1:31:35, 80 % interval 1:28:57 – 1:34:22. Riegel alone: 1:29:05 / 1:30:26 / 1:31:47.
Form on race day higher than on 27 Sep in 9/9 scenarios (fitness +287, form +133 … +242).

**Noted BEFORE the final run (so that it cannot be a post-hoc choice):**
the last three runs (27, 29, 31 Oct) were in L'Aquila (600–720 m, hilly); the baseline fell
from 1.617 (21 Oct, Milan) to 1.572. The change is within one standard deviation. Step 2
found no L'Aquila penalty on the steady EF, so the method is NOT changed. After the race a
sensitivity analysis will recompute g with Milan runs only and report both.
The prediction is probably conservative: the freshness term (positive in all scenarios)
is not used.

---

## 2026-11-06 — Re-planning 1 (data to Thu 5 Nov)

Runs added: Tue 3 Nov easy 9 km (75 TRIMP), Thu 5 Nov 4×1500 m threshold, Milan,
137 TRIMP (new max for the quality session; estimated 124 from km).
(First run of the script missed the 5 Nov file: always check "Last run:" in the output.)
Weekly cap now 431 (the week of the 31 Oct long run is complete).

Robust plan from 6 Nov: Sun 8 long 187 / 19.4 km, Tue 10 easy 89, Thu 12 quality 55 / 6.2 km,
Sun 15 long 117 / 12 (fixed), Tue 17 38, Thu 19 44. Worst case: robust 96.3 %,
nominal 91.5 %, usual 79.8 %. Athlete's plan: nominal 95.6 %, worst 81.1 %
(robust plan in the nominal scenario: 98.4 %).

Where the 2.8 points (nominal scenario) between the athlete's plan and the robust plan
come from, by the influence curve f(m) = a1^(m-1) − 2 a2^(m-1):
- Sun 8 + Mon 9 (47 + 170) vs Sun 8 (187): about +7 for the athlete (m = 13–14, f ≈ 0.4);
- Tue 10 51 vs 89: −13; Thu 12 81 vs 55: +7;
- race week: Tue 17 (+13 TRIMP, f ≈ −0.2), Thu 19 (+16, f ≈ −0.55) and the shakeout of
  Sat 21 (26 TRIMP, f = −1): about −38, of which −26 from the shakeout alone.
→ The gap is almost entirely the race week, mostly the day-before shakeout. The model has no
priming effect (short activation before a race), so this is a known limit, not advice.
Load Sun 8 – Sun 15: athlete 464, robust 446: same total, different distribution.
The per-km rates of the plan file underestimate hard sessions (Thu 5: +10 %, Sat 31: +16 %).

---

## 2026-11-13 — Re-planning 2 (data to Thu 12 Nov), last before the race

Week actually done (differs from the athlete's plan): Sat 7 Nov unplanned 7.4 km in
Valdidentro (~1240 m a.s.l.), ~80 TRIMP; Sun 8 nothing; Mon 9 16 km with 8 at half-marathon
pace, ~186 TRIMP (HR avg 164, max 195; Garmin: "overreaching"); Tue 10 skipped;
Thu 12 4×1 km at half-marathon pace, 7.9 km, ~80 TRIMP. athlete_plan.csv updated
(past rows marked done; future unchanged).

Robust plan from 13 Nov: Sun 15 long 116 / 12 km (fixed), Tue 17 easy 43 / 4.9 km,
Thu 19 quality 44 / 4.4 km, nothing on Sat 21. With 9 days left all optimised plans
converge: worst case robust 99.3 %, nominal 99.2 %, usual training 83.7 %.
Athlete's plan: nominal 97.1 %, worst case 86.6 %. The gap (nominal) is the race week:
Tue 17 +8 TRIMP, Thu 19 +16, Sat 21 shakeout 26 at f = −1 → about 70 % of the gap is the
shakeout, which the model cannot value (no priming effect). Closed loop: identical
(re-planning after 7 days leaves only Sat 21).

**Noted BEFORE the final prediction run (pre-registration):** besides the L'Aquila runs,
the run of 7 Nov was at ~1240 m; altitude and hills may lower the measured EF and therefore
g. Method NOT changed; the post-race sensitivity analysis (Milan runs only) will exclude
both L'Aquila and Valdidentro.

---

## 2026-11-20 — FINAL PRE-REGISTERED PREDICTION (written before the race of 22 Nov)

Data up to Thu 19 Nov (last three runs in Milan: Sun 15 12 km, Tue 17 6 km easy,
Thu 19 7 km with race-pace repetitions). main_01 … main_04 re-run, then main_06
(method unchanged since 1 Nov). Output file: results/prediction_20261120.txt.

- Riegel only: 1:29:05 / 1:30:26 / 1:31:47 (e = 1.04 / 1.06 / 1.08)
- Aerobic baseline (Kalman, fixed-point smoother): 1.588 on 27 Sep → 1.525 on 19 Nov,
  g = −3.9 % ± 2.2 %
- **CENTRAL PREDICTION: 1:34:08 (4:28 /km)**
- **80 % INTERVAL: 1:31:12 – 1:37:14**
- Banister freshness check (not used): form on race day higher than on 27 Sep in 9/9
  scenarios (fitness +308, form +114 … +245).

**Hypothesis registered before the race.** The baseline kept falling during the taper even
with Milan-only runs, so altitude/hills are not the whole story. Step 3 found that fatigue
LOWERS submaximal HR (Bosquet 2008), i.e. raises the HR-based EF; the filter models this with
c2 = 4e-4, which was not significant and may be too small. If the true effect is larger, the
fatigue removed by the taper raises HR at a given speed, the filter attributes the drop to b,
and g is biased negative: the prediction would then be too slow. Test after the race:
(1) actual time vs the interval; (2) g recomputed with Milan runs only; (3) g recomputed with
the measurements before the taper (up to 8 Nov). If the race is faster than 1:31:12, this
confound is the first explanation to examine. The athlete's own target pace (4:28–4:33 /km,
1:34:16–1:36:01) is close to the central prediction; it was not used.

---

## 2026-11-22 — RACE RESULT: Milano Half Marathon

**Official chip time: 1:34:12** (4:28 /km).
Pre-registered prediction (commit 580331d, 20 Nov): central 1:34:08, 80 % interval
1:31:12 – 1:37:14 → error +4 s (+0.07 %), inside the interval.

Implied Riegel exponent: 1.115 with g = 0 (Riegel alone with e = 1.06 was 3:46 too fast);
1.062 with the estimated g = −3.9 %. The fitness term from the Kalman baseline is what
moved the prediction from 1:30:26 to the right value.

Caveats, to discuss in the report:
- a 4-second error is partly luck: the interval is about ±3 minutes;
- the athlete KNEW the prediction (and his own target pace was 4:28–4:33 /km) before the
  race: pacing to the prediction is possible (observer effect), so the agreement is weaker
  evidence than it looks;
- the pre-race hypothesis (g biased negative by the fatigue–HR confound → prediction too
  slow) is NOT supported by this result; still to check with the planned sensitivity runs
  (Milan only, measurements up to 8 Nov) and with the race file (pacing, HR drift).
- Sat 21 Nov: the planned shake-out (~20 min very easy + strides, ~3 km, ~25 TRIMP
  estimated) was done but NOT recorded: it is missing from the daily load. Effect: the
  model state of race day is slightly off (in the nominal model a load the day before the
  race has weight f = −1); no effect on the prediction (load history ends 19 Nov for g; the
  freshness check used athlete_plan.csv, which contained this session).

---

## 2026-11-27 — Phase 2: validation of the optical HR (rules fixed before the comparison)

First validation run today (easy ~35 min + 4 strides; strap → phone with HRV Logger,
watch on wrist HR only — checked in the FIT: all sensors are internal, no external HR).

Findings on the data, before any comparison:
- HRV Logger workout exports use CR-only line endings: readers now split on any line break.
- The RR export is incomplete while running: one Bluetooth packet per second, at most
  2 RR stored per packet → above ~120 bpm beats are missing (1710 s of RR in a 2303 s
  run). It is fine at rest (≤ 1 beat per packet; morning check: 297 s in 301 s).
  So the reference for the validation is the HR computed by the strap (HR export, 1 Hz);
  beat-by-beat HRV during running (e.g. DFA alpha1) is NOT possible with this setup.
- Seen before fixing the rules: Garmin summary average HR 142 bpm; strap HR per minute.

Rules (cfg.val, main_09_validation.m): absolute time, no shift; first/last 60 s excluded;
"steady" = watch speed 2.2–3.5 m/s and > 60 s after a stride; "strides" = stride start
(> 3.8 m/s) + 90 s; bias, SD, 95 % LoA, MAE, % within ±5 bpm; optical lag by
cross-correlation (±20 s, 60-s high-pass); EF bias = (HRs−HRrest)/(HRw−HRrest) − 1.
Acceptance, decided on all runs pooled (10–11 Dec): |EF bias| ≤ 2 % and steady LoA
within ±5 bpm. Single runs are provisional.

---

## 2026-11-29 / 12-01 — Validation runs 2 and 3 (descriptive notes, not new rules)

Steady-segment results (cfg.val rules of 27 Nov), strap HR always confirmed by the RR file
(2-min means within 1 bpm):

| run | time | clothing | watch temp. | bias | 95 % LoA | EF bias |
|---|---|---|---|---|---|---|
| 1 (27 Nov) | 09:05 | long sleeves, gloves | 14–23 °C | −0.6 | −11.6 / +10.3 | +0.7 % |
| 2 (29 Nov) | 12:30 | short sleeves, no gloves | 14–15 °C | −7.8 | −18.2 / +2.6 | +7.8 % |
| 3 (1 Dec) | 07:50 | long sleeves, gloves, watch under the sleeve | 9–10 °C | +8.0 | −13.3 / +29.2 | −7.4 % |

- Run 2: the optical HR stays 6–15 bpm low for most of the run (signal loss).
- Run 3: the optical HR rises to 155–170 bpm while the heart is at 143–149; cadence is
  172–175 spm and the watch reads ~167–175 in the strides → probable cadence lock.
- Run 1: signal loss in strides 2–4 (−11.5 bpm) and a slow start (first 2–3 min).
- Errors change sign between runs (pooled steady bias ≈ −0.6 bpm, but ±8 % EF per run).
  The pre-registered LoA criterion (±5 bpm) is not met; formal verdict on 10–11 Dec.
- Hypothesis formed AFTER seeing the data (to treat as exploratory): a cold sensor
  (low ambient temperature, early morning) weakens the optical signal; clothing alone
  does not prevent it (run 3). Planned run 4: midday, watch under the sleeve.

Morning HRV protocol: until 1 Dec the athlete stood up briefly to take strap and phone,
then lay down and started the recording (same every day; first 60 s are dropped). From
2 Dec: strap and phone on the bedside table; if he has to stand up, wait 2 min lying
down before starting. Late measurements (26, 28, 29 Nov, 10:00–11:30) are the low ones
(ln rMSSD 4.10–4.26, HR 53–60) — valid, kept in the series.

---

## 2026-12-03 — Validation run 4 (last of the series)

11:44, ambient ~3 °C. Wrist covered by two sleeves (thermal base layer + light sweatshirt)
and a glove; watch temperature 22–24 °C for the whole run (vs 9–10 °C in run 3).
Steady: bias −0.1 bpm, SD 4.4, 95 % LoA −8.9 / +8.6, 85 % within ±5 bpm, EF bias +0.1 %.
The remaining spread comes mostly from the first 5–8 min (optical slow to follow the HR
rise). Lag estimate (+12 s, correlation 0.37) not meaningful: a very even run.

Exploratory (hypothesis formed after runs 2–3): EF bias vs watch temperature —
run 1 14–23 °C +0.7 %; run 2 14–15 °C +7.8 %; run 3 9–10 °C −7.4 %; run 4 22–24 °C +0.1 %.
Warm sensor → small error; cold sensor → large error of either sign. n = 4: to present as
exploratory, not as proof. Practical recipe that worked: double sleeve + glove over the watch.
Formal verdict and sensor decision: 10–11 Dec.
Confounds of run 4 (told by the athlete after the run): he could not see the watch, so he
paced by the strap HR shown live on the phone (target < 148 bpm, the easy-run target of
his plan), phone in the LEFT hand, watch on the RIGHT wrist. So (a) the HR was kept very
even by the athlete acting as a closed-loop controller (fewer transients, easier for the
optical sensor); (b) the watch arm swung normally (phone in the other hand), so a change
of arm motion is unlikely to explain the result. Warm sensor and even HR are confounded
in this run.

---

## 2026-12-06 — "Log HRV" on the watch works; step-test rules fixed (before test 1)

Easy 10 km with the HRM 600 connected to the Instinct 2 Solar and Log HRV on: the FIT has
3450 'hrv' messages, 8595 RR intervals, sum 3460 s for a 3441 s recording → complete
(unlike the phone, which loses beats above ~120 bpm). Artifacts (> 5 % from the local
median) ~1–2.5 % per 2-min window. Exploratory DFA alpha1 on 2-min windows: 0.63–0.70 at
147–153 bpm, 1.15 at 142 bpm. This run's HR comes from the strap, not the wrist: flag it
when the sensor decision (10–11 Dec) is applied to the load/EF series.

Step-test rules (cfg.step, main_10_steptest.m), fixed today, before test 1 (10 Dec):
stages = 8 consecutive laps of 200–280 s (LAP at every change of speed, Auto Lap off);
input = lap average speed; first-order model tau·HR' = −HR + a + K·u + d·t fitted by
least squares on the strap HR → K, tau, drift, RMSE, steady HR at 10 and 13 km/h;
model-free HR and EF in the last 60 s of each stage; DFA alpha1 (n = 4–16) on the last
120 s of each stage, artifacts > 5 % removed, window valid if ≤ 5 % artifacts;
0.75 ~ VT1. Comparison across the 4 tests (10 Dec, 14 Jan, 4 Feb, 18 Feb) from April.

---

## 2026-12-10 — Step test 1 (track, 19:14, ~10–14 °C, evening)

Deviation: GPS problems during the warm-up → the athlete finished the warm-up by feel,
DELETED that activity and started a new one at the start of stage 1. Not recorded:
15' warm-up + 10' cool-down at 6:15–6:30 /km, HR < 145 (≈ 30 TRIMP, ≈ 4 easy km).
Handled like the 21 Nov shakeout: noted, not corrected (negligible for the model).
GPS was fine during the 8 stages (lap times consistent with the track distance).
Future tests: same time (~19:15), wait for GPS standing still, never stop the activity.

Results (main_10_steptest, rules of 6 Dec):
- stages from laps; speeds 9.96–10.05 and 12.93–13.09 km/h; RR 4797 beats, cover 1.005;
  artifacts 0–1.8 % per window.
- first-order model: K = 6.45 bpm per km/h, tau = 36 s, drift = +0.31 bpm/min,
  RMSE = 2.7 bpm; steady HR at 10 / 13 km/h (mid-test) = 141.3 / 160.7 bpm.
- last-60-s HR, slow stages: 133.8 → 135.8 → 141.8 → 145.1 (drift); fast: 161.6, 158.8,
  161.2, 164.7. EF slow 1.87 → 1.67, fast 1.82–1.89.
- DFA alpha1: slow 0.80–0.92 (mean 0.85), fast 0.49–0.68 (mean 0.60) → the 0.75 crossing
  (≈ VT1) lies between 10 and 13 km/h.
- Exploratory (not a pre-registered output): linear fit of alpha1 vs stage HR (r = −0.87)
  crosses 0.75 at ≈ 148 bpm, ≈ 11.2 km/h (5:21 /km) — consistent with the easy-run HR cap
  (148) of the athlete's plan.

## 2026-12-11 — Validation: formal verdict (rules of 27 Nov)

Pooled over the 4 runs, "steady" segment (n = 8922 s): bias −0.5 bpm, SD of the
differences 8.9 bpm (within + between runs), 95 % LoA −18.0 / +16.9 bpm, 54.5 % of the
samples within ±5 bpm, EF bias +0.5 %. Per run EF bias: +0.7, +7.8, −7.4, +0.1 %.
Criterion: |EF bias| ≤ 2 % → met on average; LoA within ±5 bpm → NOT met.
VERDICT: the optical HR is NOT accepted for single-run efficiency measurements in these
(winter) conditions. On average it is unbiased (no systematic offset detected, but the
uncertainty of the mean offset is large: run-to-run SD of the EF bias ≈ 6 %).
Sensor decision: see next entry.

## 2026-12-11 — Sensor decision (athlete's choice, after the verdict)

Option B: from 12 Dec 2026 every run is recorded with the HRM 600 chest strap connected to
the watch, Log HRV on (cfg.device.strapFrom). Reason given by the athlete: with the strap he
trains better, because he sees the true HR and modulates the pace on it.
Consequences, fixed now:
- the Stramilano prediction (by 19 Mar) uses the November method unchanged: no correction
  for the sensor change. The validation estimate of the offset (EF +0.5 %, uncertainty of
  the mean ≈ ±4 %) is reported in the prediction as an extra, unquantified source of error;
- the EF series has a known break on 12 Dec (optical → strap): in the April analysis the
  baseline before/after is compared, and runs after 12 Dec are expected to be less noisy;
- runs on 6, 8 and 10 Dec were already recorded with the strap;
- note for the model: the athlete now regulates easy runs on HR (cap 148 bpm), i.e. closed
  loop on HR: speed, not HR, becomes the free variable of easy runs.

## 2026-12-11 — Ski week: dates confirmed and load rule fixed (before the data exist)

Ski week 27 Feb – 6 Mar 2027; back to running training on Mon 8 Mar (Stramilano 21 Mar,
prediction committed by 19 Mar). Rule (cfg.ski):
- MAIN: input = running TRIMP only, exactly as in November → ski days have w = 0.
  The ski week therefore looks to the model like 8 days of rest.
- SENSITIVITY (reported next to the prediction, never replacing it): each ski session
  recorded with watch + chest strap (activity "Ski"/"Sci"), Banister TRIMP from the same HR
  formula added to w. No expected direction is stated: the ski load ends 15 days before
  the race, when (tau1 = 42 d, tau2 = 7 d) its fatigue has mostly decayed but its fitness
  part has not, and its effect on the prediction goes through the estimated states.
- Morning HRV continues during the ski week if possible; tag the days "travel"/"altitude".
