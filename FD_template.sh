#!/bin/bash
#SBATCH --job-name=fd_tmask
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=12G
#SBATCH --time=00:30:00
#SBATCH --output=fd_tmask_%A_%a.log
#SBATCH --error=fd_tmask_%A_%a.err
#SBATCH --mail-type=END,FAIL
#SBATCH --mail-user=dumbr174@otago.student.ac.nz
#SBATCH --array=0-23

base_path="/projects/sciences/psychology/imageotago/dumbr174/PFMtrial1/processed/bids/derivatives"
tmask_script="/projects/sciences/psychology/imageotago/dumbr174/PFMtrial1/make_tmask.py"
TR="1.355"
FD_THRESH="0.3"

module load python/3.13.0-e2wrr3t
source ~/pfm_env/bin/activate

declare -a combinations=(
  "pfm01 a" "pfm01 b"
  "pfm02 a" "pfm02 b"
  "pfm03 a" "pfm03 b"
  "pfm04 a" "pfm04 b"
  "pfm05 a" "pfm05 b"
  "pfm07 a" "pfm07 b"
  "pfm08 a" "pfm08 b"
  "pfm09 a" "pfm09 b"
  "pfm10 a" "pfm10 b"
  "pfm11 a" "pfm11 b"
  "pfm12 a" "pfm12 b"
  "pfm13 a" "pfm13 b"
)

combo=(${combinations[$SLURM_ARRAY_TASK_ID]})
subject=${combo[0]}
session=${combo[1]}

confounds="$base_path/fmriprep/sub-${subject}/ses-${session}/func/sub-${subject}_ses-${session}_task-rest_run-001_desc-confounds_timeseries.tsv"
out_dir="$base_path/completed_preprocessing/multiecho/sub-${subject}/ses-${session}"
out_mask="$out_dir/sub-${subject}_ses-${session}_task-rest_run-001_tmask.txt"

echo "=== FD mask: sub-${subject} ses-${session} ==="

# The /projects filesystem is intermittently invisible on compute nodes, so the
# file can appear "missing" transiently. Retry a few times before giving up.
max_tries=6
wait_s=15
found=0
for try in $(seq 1 $max_tries); do
  if [ -f "$confounds" ]; then
    found=1
    break
  fi
  echo "[try $try/$max_tries] confounds not visible yet, waiting ${wait_s}s..."
  sleep $wait_s
done

if [ $found -ne 1 ]; then
  echo "ERROR: confounds not found after $max_tries tries: $confounds"
  echo "  (if this persists across reruns, the file may genuinely be missing - check fMRIPrep output)"
  exit 1
fi

python3 "$tmask_script" "$confounds" "$TR" "$out_mask" --fd-thresh "$FD_THRESH"
rc=$?
if [ $rc -ne 0 ]; then
  echo "ERROR: make_tmask.py failed (rc=$rc) for sub-${subject} ses-${session}"
  exit $rc
fi

echo "Done sub-${subject} ses-${session}"