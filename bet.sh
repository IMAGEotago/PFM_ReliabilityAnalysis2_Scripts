#!/bin/bash
#SBATCH --job-name=BET
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --mem=30G
#SBATCH --time=2:00:00
#SBATCH --output=BET_%j.log
#SBATCH --error=BET_%j.err
#SBATCH --mail-type=END,FAIL
#SBATCH --mail-user=dumbr174@otago.student.ac.nz

base_path="/projects/sciences/psychology/imageotago/dumbr174/PFMtrial1/processed/bids/derivatives"
out_dir="$base_path/BET"
mkdir -p "$out_dir"
image="/home/dumbr174/my_images/tigrlab_fmriprep_ciftify_v1.3.2-2.3.3-2019-08-16-bf3f7a4da448.simg"

# T1 image paths
T1_1="$base_path/ciftify_me/sub-pfm03_ses-a/MNINonLinear/T1w.nii.gz"
T1_2="$base_path/HCP_S1200_Average_Data/HCP_S1200_Atlas_Z4_pkXDZ/S1200_AverageT1w_restore.nii.gz"

# Run BET for T1 image 1 (me)
singularity exec --cleanenv \
  -B "$base_path":"$base_path" \
  -B "$(dirname $T1_1)":"$(dirname $T1_1)" \
  "$image" \
  bet "$T1_1" "$out_dir/T1_pfm03_me_brain" -f 0.37 -g -0.1 -R -m

# Run BET for T1 image 2 (HCP S1200 group average)
singularity exec --cleanenv \
  -B "$base_path":"$base_path" \
  "$image" \
  bet "$T1_2" "$out_dir/T1_group_brain" -f 0.38 -g -0.12 -S -R -m