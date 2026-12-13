#!/usr/bin/env bash
# run from directory where this script is
cd "$(dirname "$0")" || exit 1
EXAMPLE_DIR=$PWD

echo
echo "$EXAMPLE_DIR : starting"
echo
echo "This example shows how to use TBKOSTER.x to compute the forces on a Pt dimer"

# set the needed environment variables
. ../../../environment_variables

rm -f Etot_vs_force*

# TBKOSTER writes its post-processing output into this directory
mkdir -p scf

echo '@# a f Etot' > Etot_vs_forces.dat

for a in 1.90 1.92 1.94 1.96 1.98 2.00 2.02 2.04 2.06 2.08 2.10 ; do


  echo "a= ${a}"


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
 v_factor =${a}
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
 pbc = 0, 0, 0
 r_coord='direct'
 r(1,:) =      0.0000000     0.0000000     0.0000000
 r(2,:) =      0.0000000     0.0000000     1.0000000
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

fz=$(awk '/f\(1,:\)/ {print $5; exit}' ./scf/out_log.txt)
en=$(awk '$1 == "en" {print $3; exit}' out_energy.txt)

if [ -z "$fz" ] || [ -z "$en" ]; then
  echo "ERROR: missing force or energy for a= $a" >&2
  exit 1
fi

printf '%s\t%s\t%s\n' "$a" "$fz" "$en" >> Etot_vs_forces.dat

done

