#!/usr/bin/env bash
# run from directory where this script is
cd "$(dirname "$0")" || exit 1
EXAMPLE_DIR=$PWD

echo
echo "$EXAMPLE_DIR : starting"
echo
echo "This example shows how to use TBKOSTER.x to calculate the forces for 4 slabs of Au(111)"

# set the needed environment variables
. ../../../environment_variables

a=2.88499566724111
rm -f out*
# TBKOSTER writes its post-processing output into this directory
rm -rf scf
mkdir -p scf

printf '@# a fz Etot\n' > Etot_vs_forces.dat

for dx in -0.1 -0.09 -0.08 -0.07 -0.06 -0.05 -0.04 -0.03 -0.0288 -0.02304 -0.01728 -0.01152 -0.00576 0 0.00576 0.01152 0.01728 0.02304 0.0288 0.03 0.04 0.05; do

  echo "dx= ${dx}"

cat > in_master.txt<<EOF
&calculation
 processing = 'scf'
 post_processing='forces'
 post_processing_dir = 'scf'
 /
&units
 length='ang'
 energy='ev'
 time='fs'
 mass='hau'
 /
&element
 ne = 1
 symbol(1) = 'Au'
 q(1)   = 11.0
 q_d(1) = 10
 u_lcn(1)=20
 /
&element_tb
 filename(1) = '$TBPARAM_DIR/au_par_fcc_bcc_sc_lda_fl'
 /
&lattice
 v_factor = $a
 v(1,:) = 1.0 0.0 0.0
 v(2,:) =-0.5 0.866025403784438 0
 v(3,:) = 0.0 0.0 0.1061445555206044D+02 
 /
&atom
 ns = 1
 na = 4 
 ntag = 1
 tag(1) = 'Au'
 stag(1)=4 
 pbc = 5, 5, 0 
 r_coord='cartesian'
 r(1,:) =      0.0000000     0.0000000     $dx
 r(2,:) =      1.4424978    -0.8328265    -2.3555892
 r(3,:) =     -1.4424978     0.8328265    -4.7111783
 r(4,:) =      0.0000000     0.0000000    -7.0667677
 /
&mesh
 type = 'mp'
 gx = 10 , 10 , 1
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

fz=$(awk '/f\(1,:\)/ {gsub(",", ""); print $5; exit}' ./scf/out_log.txt)
en=$(awk '$1 == "en" {print $3; exit}' out_energy.txt)

if [ -z "$fz" ] || [ -z "$en" ]; then
  echo "ERROR: missing energy or force for dx= ${dx}" >&2
  exit 1
fi

printf '%s\t%s\t%s\n' "$dx" "$fz" "$en" >> Etot_vs_forces.dat

cp ./scf/out_log.txt "./scf/out_log${dx}.txt"

done
