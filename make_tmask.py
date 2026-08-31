#!/usr/bin/env python3
"""Generate a respiration-filtered FD temporal mask from fMRIPrep confounds."""

import argparse
import numpy as np
import pandas as pd
from scipy.signal import butter, filtfilt


def stopband_filter(data, tr, low=0.2, high=0.35, order=2):
    # Butterworth band-stop on the motion params to remove respiration
    # (0.2-0.35 Hz) before FD is computed, so breathing isn't read as motion.
    fs = 1.0 / tr
    nyq = fs / 2.0
    hi = high
    if hi >= nyq:  # can't notch above Nyquist; clamp (happens only if TR is long)
        hi = 0.98 * nyq
        print(f"[warn] stopband high edge {high} Hz >= Nyquist {nyq:.3f} Hz; clamped to {hi:.3f} Hz.")
    wl, wh = low / nyq, hi / nyq
    b, a = butter(order, [wl, wh], btype="bandstop")
    padlen = 3 * max(len(a), len(b))
    if data.shape[0] <= padlen:
        print(f"[warn] run too short ({data.shape[0]} vols) for filtfilt; returning unfiltered.")
        return data
    return np.column_stack([filtfilt(b, a, data[:, i]) for i in range(data.shape[1])])


def compute_fd(mot, radius=50.0, step=2):
    m = mot.copy()
    m[:, 3:] = m[:, 3:] * radius        # rotations (rad) -> mm on a 50 mm sphere (Power convention)
    fd = np.zeros(m.shape[0])
    fd[step:] = np.abs(m[step:, :] - m[:-step, :]).sum(axis=1)  # backward difference over `step` TRs
    return fd


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("confounds", help="fMRIPrep *_desc-confounds_timeseries.tsv")
    ap.add_argument("tr", type=float, help="Repetition time in SECONDS (e.g. 1.355)")
    ap.add_argument("out", help="output Tmask text file")
    ap.add_argument("--fd-thresh", type=float, default=0.3, help="FD threshold in mm (default 0.3)")
    ap.add_argument("--step", type=int, default=2, help="backward-difference in TRs (default 2)")
    ap.add_argument("--no-filter", action="store_true", help="skip respiration filtering")
    ap.add_argument("--expect-vols", type=int, default=640,
                    help="expected volume count; warns if different (0 disables; default 640)")
    args = ap.parse_args()

    # the six realignment parameters (translations mm, rotations rad)
    df = pd.read_csv(args.confounds, sep="\t")
    cols = ["trans_x", "trans_y", "trans_z", "rot_x", "rot_y", "rot_z"]
    missing = [c for c in cols if c not in df.columns]
    if missing:
        raise SystemExit(f"Missing expected confound columns: {missing}")
    mot = np.nan_to_num(df[cols].to_numpy(dtype=float))

    # compute FD both ways so we can report what the respiration filter did
    fd_unfilt = compute_fd(mot, radius=50.0, step=args.step)
    mot_used = mot if args.no_filter else stopband_filter(mot, args.tr)
    fd = compute_fd(mot_used, radius=50.0, step=args.step)

    # 1 = keep (FD < thresh), 0 = censor; first `step` frames have no valid difference
    tmask = (fd < args.fd_thresh).astype(int)
    tmask[:args.step] = 0

    np.savetxt(args.out, tmask, fmt="%d")
    kept = int(tmask.sum())
    total = tmask.size

    print(f"[ok] {args.out}")
    print(f"[ok] kept {kept}/{total} volumes ({100*kept/total:.1f}%), "
          f"censored {total-kept} (FD>={args.fd_thresh} mm or edge).")
    print(f"[ok] filtered mean FD = {fd[args.step:].mean():.4f} mm, max = {fd.max():.4f} mm")

    # self-checks: flag anything that means the mask shouldn't be trusted as-is
    warns = []
    if args.expect_vols > 0 and total != args.expect_vols:  # confounds length must match your BOLD
        warns.append(f"volume count is {total}, expected {args.expect_vols}. "
                     f"Confounds length differs from your BOLD - do NOT trust this mask until you know why.")
    frac = kept / total
    if frac < 0.20:   # too little data survives - may be unusable, esp. for per-session edges
        warns.append(f"only {100*frac:.1f}% of frames kept - session may be too motion-heavy, "
                     f"especially for per-session edges.")
    if frac > 0.995:  # almost nothing censored - suspicious, check motion params aren't ~0
        warns.append(f"{100*frac:.1f}% kept - almost nothing censored. Check FD isn't near-zero everywhere.")
    if not args.no_filter:  # confirm the filter lowered FD (its whole purpose)
        mf, mu = fd[args.step:].mean(), fd_unfilt[args.step:].mean()
        if mu > 0:
            print(f"[ok] unfiltered mean FD = {mu:.4f} mm  ->  filter reduced mean FD by {100*(1-mf/mu):.1f}%")
        if mf > mu:
            warns.append("filtered FD is HIGHER than unfiltered - filter may be misbehaving on this run.")

    for w in warns:
        print(f"[WARN] {w}")
    if not warns:
        print("[ok] all self-checks passed.")


if __name__ == "__main__":
    main()