#!/bin/bash
#SBATCH --job-name=fd_censor_prectify
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=2
#SBATCH --mem=16G
#SBATCH --time=01:00:00
#SBATCH --output=fd_censor_%A_%a.log
#SBATCH --error=fd_censor_%A_%a.err
#SBATCH --mail-type=END,FAIL
#SBATCH --mail-user=dumbr174@otago.student.ac.nz
#SBATCH --array=0-23  # 12 participants x 2 sessions

# Load necessary modules
module load apptainer/FSL/6.0.7

# Define all subject/session combinations
declare -a combinations=(
  "pfm01 a"
  "pfm01 b"
  "pfm02 a"
  "pfm02 b"
  "pfm03 a"
  "pfm03 b"
  "pfm04 a"
  "pfm04 b"
  "pfm05 a"
  "pfm05 b"
  "pfm07 a"
  "pfm07 b"
  "pfm08 a"
  "pfm08 b"
  "pfm09 a"
  "pfm09 b"
  "pfm10 a"
  "pfm10 b"
  "pfm11 a"
  "pfm11 b"
  "pfm12 a"
  "pfm12 b"
  "pfm13 a"
  "pfm13 b"
)

# Get the current combination from the SLURM array index
combination=(${combinations[$SLURM_ARRAY_TASK_ID]})
subject=${combination[0]}
session=${combination[1]}

base_path="/projects/sciences/psychology/imageotago/dumbr174/PFMtrial1/processed/bids/derivatives"

# Input files (output of the mgtr_denoise step)
output_dir="$base_path/completed_preprocessing/multiecho/sub-${subject}/ses-${session}"
nifti_in="$output_dir/sub-${subject}_ses-${session}_task-rest_space-T1w_desc-medenoisedmgtr_bold.nii.gz"
tmask="$output_dir/sub-${subject}_ses-${session}_task-rest_run-001_tmask.txt"
nifti_out="$output_dir/sub-${subject}_ses-${session}_task-rest_space-T1w_desc-medenoisedmgtrcensored_bold.nii.gz"

echo "Censoring (pre-ciftify) for sub-${subject} ses-${session} ..."

# Check if input files exist
if [[ ! -f "$nifti_in" ]]; then
    echo "Error: MGTR-denoised file not found: $nifti_in"
    exit 1
fi

if [[ ! -f "$tmask" ]]; then
    echo "Error: tmask file not found: $tmask"
    exit 1
fi

# Build the list of kept (0-indexed) volume numbers from the tmask, one per line --
# this is the more common convention for an "ascii file" argument in FSL tools,
# and avoids the buffer overflow fslselectvols hits with a long inline comma string.
vol_list_file="$output_dir/sub-${subject}_ses-${session}_kept_vols.txt"
awk '{if ($1==1) print (NR-1)}' "$tmask" > "$vol_list_file"

n_total=$(wc -l < "$tmask")
n_kept=$(awk '{s+=$1} END{print s}' "$tmask")

if [[ ! -s "$vol_list_file" ]]; then
    echo "Error: tmask retains 0/$n_total volumes for sub-${subject} ses-${session} - cannot censor to nothing."
    exit 1
fi

echo "Keeping $n_kept/$n_total volumes"

# Step: select the kept volumes from the NIFTI (--vols points at the file, not an inline string)
apptainer run /opt/apptainer_img/fsl-6.0.7.12.sif \
fslselectvols -i "$nifti_in" -o "$nifti_out" --vols="$vol_list_file"
rc=$?

if [[ $rc -ne 0 ]]; then
    echo "Error: fslselectvols failed (rc=$rc) for sub-${subject} ses-${session}"
    exit $rc
fi

# Verify the output actually contains the expected number of volumes.
# This confirms the --vols=file format was interpreted correctly by fslselectvols
# rather than assuming success just because the command exited with rc=0.
dim4=$(apptainer run /opt/apptainer_img/fsl-6.0.7.12.sif fslinfo "$nifti_out" | awk '$1=="dim4" {print $2}')

if [[ -z "$dim4" ]]; then
    echo "Error: could not read dim4 from fslinfo for $nifti_out - cannot verify output"
    exit 1
fi

if [[ "$dim4" -ne "$n_kept" ]]; then
    echo "Error: output volume count mismatch for sub-${subject} ses-${session}"
    echo "  expected (n_kept from tmask): $n_kept"
    echo "  actual (dim4 in output file): $dim4"
    echo "  --vols=file format may not have been interpreted as expected - do not trust this output."
    exit 1
fi

echo "Verified: output contains $dim4 volumes, matching expected n_kept=$n_kept"

echo "Censoring completed for sub-${subject} ses-${session}"
echo "Output file: $nifti_out"