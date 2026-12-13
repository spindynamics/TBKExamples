#!/usr/bin/env bash
# run from directory where this script is
cd "$(dirname "$0")" || exit 1
EXAMPLE_DIR=$PWD

echo
echo "$EXAMPLE_DIR : starting"
echo
echo "This example shows how to use TBKOSTER.x to compute the forces"

# set the needed environment variables
. ../../../environment_variables

# TBKOSTER writes its post-processing output into this directory
mkdir -p scf

printf '# k x en Fx1 Fy1 Fz1 Fx2 Fy2 Fz2\n' > results.dat

v_factor=6.0
epsilon=0.001
evaluated_z=0.45

for k in 10; do

for i in 0 1 2 3 4 5 6 7 8 9 10; do

z=$(echo "${evaluated_z}*(1.0+${epsilon}*(${i}-5))" | bc -l)

echo "Compute Energy for z=${z}"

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
 v_factor = ${v_factor}
 v(1,:) = 1 0 0
 v(2,:) = 0 1 0
 v(3,:) = 0 0 1 
 /
&atom
 ns = 1
 na = 2
 ntag = 1
 tag(1) = 'Pt'
 stag(1)= 2
 pbc = 5, 5, 5
 r(1,:) =      0.00     0.00     0.00
 r(2,:) =      0.5     0.5     ${z}
 /
&mesh
 type = 'mp'
 gx = ${k}, ${k}, ${k}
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

f1=$(awk '/f\(1,:\)/ {gsub(",", ""); printf "%.6f %.6f %.6f", $3, $4, $5; exit}' ./scf/out_log.txt)
f2=$(awk '/f\(2,:\)/ {gsub(",", ""); printf "%.6f %.6f %.6f", $3, $4, $5; exit}' ./scf/out_log.txt)
en=$(awk '$1 == "en" {print $3; exit}' out_energy.txt)
x=$(echo "sqrt(3)*${z}*${v_factor}" | bc -l)

if [ -z "$en" ] || [ -z "$f1" ] || [ -z "$f2" ]; then
  echo "ERROR: missing energy or forces for z=${z}" >&2
  exit 1
fi

printf '%s %s %s %s %s\n' "$k" "$x" "$en" "$f1" "$f2" >> results.dat

done
done
