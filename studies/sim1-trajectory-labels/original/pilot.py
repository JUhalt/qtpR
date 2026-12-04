"""QTP exploratory Monte Carlo pilot, 2026-12-04.
Synthetic normal estimates on a correlation-like scale; not an empirical meta-analysis.
Run with Python 3, numpy: python pilot.py
"""
import csv
from pathlib import Path
import numpy as np

SEED = 20261204
REPS = 5000
RELATIONS = 20
FOLLOWUPS = 10
THRESHOLD = np.log(19)
# (name, true founding effect, true final effect, founding SE, follow-up SE start/end)
SCENARIOS = [
    ('stable_moderate', .50, .50, .10, .05, .05),
    ('stable_small', .20, .20, .10, .05, .05),
    ('stable_imprecise_founder', .50, .50, .20, .05, .05),
    ('stable_declining_precision', .50, .50, .10, .05, .25),
    ('drift_toward_null', .50, .05, .10, .05, .05),
    ('drift_away_from_null', .50, .75, .10, .05, .05),
]

def score(y, delta, se, founder_se):
    lr = (y*y - (y-delta)**2)/(2*se**2)
    hq_original = np.where(lr > THRESHOLD, lr, 0.)
    hq_signed = np.where(np.abs(lr) > THRESHOLD, lr, 0.)
    v = se**2 + founder_se**2
    bf = .5*(np.log(se**2/v) + y*y/se**2 - (y-delta)**2/v)
    return hq_original, hq_signed, bf

def main():
    rng = np.random.default_rng(SEED)
    # Common random numbers across scenarios; separate independent draws within each program.
    eps0 = rng.standard_normal((REPS, RELATIONS, 1))
    eps = rng.standard_normal((REPS, RELATIONS, FOLLOWUPS))
    rows = []
    for name, theta0, theta_end, s0, s1, s_end in SCENARIOS:
        founder = theta0 + s0*eps0
        means = np.linspace(theta0, theta_end, FOLLOWUPS+1)[1:]
        se = np.linspace(s1, s_end, FOLLOWUPS)
        y = means + se*eps
        original, signed, bf = score(y, founder, se, s0)
        signed_norm = signed*se**2
        _, founding_signed, _ = score(founder, founder, s0, s0)
        abs_error = np.abs(y-founder)
        oracle_error = np.abs(y-theta0)
        # Summarize per-program averages, not individual rows as independent replicates.
        metrics = {
            'founder_mae': np.zeros(REPS),
            'founder_signed_norm': (founding_signed*s0**2).mean((1,2)),
            'heldout_mae': abs_error.mean((1,2)),
            'heldout_oracle_mae': oracle_error.mean((1,2)),
            'heldout_signed_norm': signed_norm.mean((1,2)),
            'early_heldout_signed_norm': signed_norm[:,:,:5].mean((1,2)),
            'late_heldout_signed_norm': signed_norm[:,:,5:].mean((1,2)),
            'early_heldout_mae': abs_error[:,:,:5].mean((1,2)),
            'late_heldout_mae': abs_error[:,:,5:].mean((1,2)),
            'zero_original_rate': (original==0).mean((1,2)),
            'negative_signed_rate': (signed<0).mean((1,2)),
            'late_negative_signed_rate': (signed[:,:,5:]<0).mean((1,2)),
            'late_negative_bf_rate': (bf[:,:,5:]<0).mean((1,2)),
            'late_zero_signed_rate': (signed[:,:,5:]==0).mean((1,2)),
            'late_heldout_bayes_norm': (bf[:,:,5:]*se[5:]**2).mean((1,2)),
        }
        row = {'scenario': name, 'replications': REPS, 'relations': RELATIONS, 'followups': FOLLOWUPS, 'true_founder':theta0, 'true_final':theta_end,'founder_se':s0,'followup_se_start':s1,'followup_se_end':s_end}
        for key, value in metrics.items():
            row[key] = float(value.mean())
            row[key+'_mcse'] = float(value.std(ddof=1)/np.sqrt(REPS))
        rows.append(row)
    out = Path(__file__).resolve().parent / 'pilot_results.csv'
    with out.open('w', newline='') as f:
        writer=csv.DictWriter(f,fieldnames=list(rows[0]))
        writer.writeheader(); writer.writerows(rows)
    for r in rows:
        print(r['scenario'], ' '.join(f'{key}={r[key]:.4f}' for key in ['founder_signed_norm','heldout_signed_norm','early_heldout_signed_norm','late_heldout_signed_norm','early_heldout_mae','late_heldout_mae','zero_original_rate','late_negative_signed_rate','late_negative_bf_rate','late_zero_signed_rate']))

if __name__=='__main__':
    # Algebraic checks for the signed score and BF limit.
    y = np.array([.2,.8]); se = np.array([.01,.01]); delta=y.copy()
    _, signed, bf = score(y,delta,se,0.)
    np.testing.assert_allclose(signed*se**2, delta**2/2)
    np.testing.assert_allclose(signed,bf)
    main()
