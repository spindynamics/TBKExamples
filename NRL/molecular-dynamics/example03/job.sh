#!/usr/bin/env bash
# run from directory where this script is
cd "$(dirname "$0")" || exit 1
EXAMPLE_DIR=$PWD

echo
echo "$EXAMPLE_DIR : starting"
echo
echo "This example shows how to use TBKOSTER.x to compute the forces on a trimer"

# set the needed environment variables
. ../../../environment_variables

# TBKOSTER writes its post-processing output into this directory
rm -rf scf
mkdir -p scf

# removing things before computation
rm -f out_* in_master* results.dat

y=$(echo "sqrt(3.0)" | bc -l)

cat > in_master.txt<<EOF
&calculation
 processing = 'scf'
 post_processing= 'forces'
 post_processing_dir= 'scf'
 /
&units
 length='ang'
 energy='ev'
 time='fs'
 mass='hau'
 /
&element
 ne = 1
 symbol(1) = 'Pt'
 q(1)   = 10.0
 q_d(1) = 8.8
 u_lcn(1)=20
 /
&element_tb
 filename(1) = '$TBPARAM_DIR/pt_par_fcc_bcc_sc_lda_fl'
 /
&lattice
 v_factor = 1.0
 v(1,:) = 1 0 0
 v(2,:) = 0 1 0
 v(3,:) = 0 0 1 
 /
&atom
 ns = 1
 na = 3
 ntag = 1
 tag(1) = 'Pt'
 stag(1)= 3
 pbc = 0, 0, 0
 r_coord='cartesian'
 r(1,:) = 0.0 0.0 0.0
 r(2,:) = 0.0 ${y} 1.0
 r(3,:) = 0.0 0.0 2.0
 /
&mesh
 type = 'mp'
 gx = 1, 1, 1
 dx = 0, 0, 0
 /
&hamiltonian_tb
 /
&energy
 smearing = 'mv'
 degauss = 0.05
 /
&mixing
 alpha = 0.1
 /
&scf
 delta_en=0.0001
 delta_q=0.0001
 verbose=.false.
 ni_max=200
 /
&forces
 computed=.true.
 /
EOF

# Run TBKOSTER
$BIN_DIR/TBKOSTER.x

f1=$(awk '/f\(1,:\)/ {gsub(",", ""); printf "%.6f %.6f %.6f %.4f", $3, $4, $5, sqrt($3*$3+$4*$4+$5*$5); exit}' ./scf/out_log.txt)
f2=$(awk '/f\(2,:\)/ {gsub(",", ""); printf "%.6f %.6f %.6f %.4f", $3, $4, $5, sqrt($3*$3+$4*$4+$5*$5); exit}' ./scf/out_log.txt)
f3=$(awk '/f\(3,:\)/ {gsub(",", ""); printf "%.6f %.6f %.6f %.4f", $3, $4, $5, sqrt($3*$3+$4*$4+$5*$5); exit}' ./scf/out_log.txt)
en=$(awk '$1 == "en" {print $3; exit}' out_energy.txt)

if [ -z "$en" ] || [ -z "$f1" ] || [ -z "$f2" ] || [ -z "$f3" ]; then
  echo "ERROR: missing energy or forces" >&2
  exit 1
fi

printf '# en Fx1 Fy1 Fz1 F1 Fx2 Fy2 Fz2 F2 Fx3 Fy3 Fz3 F3\n' > results.dat
printf '%s %s %s %s\n' "$en" "$f1" "$f2" "$f3" >> results.dat
