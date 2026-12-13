#!/usr/bin/env bash
# run from directory where this script is
cd "$(dirname "$0")" || exit 1
EXAMPLE_DIR=$PWD

echo
echo "$EXAMPLE_DIR : starting"
echo
echo "Forces for the Cr triangular trimer to a non-collinear magnetic calculation."

# set the needed environment variables
. ../../../environment_variables

rm -f out*
# TBKOSTER writes its post-processing output into this directory
rm -rf scf
mkdir -p scf
rm -f tempo tempo2
rm -f Etot_vs_force*

printf '@# a fx Etot\n' > Etot_vs_forces.dat

for dx in  -0.04 -0.035 -0.03 -0.025 -0.02 -0.01 0 0.01 0.02 0.025 0.03 0.035 0.04  ; do

  echo "dx= ${dx}"

# verbose=.true. is not usable here: TBKOSTER 1.9.5.0 segfaults on an
# absent optional argument (merge() in atom_mod.write_txt_formatted)
cat > in_master.txt<<EOF
&units
 energy = 'eV'
 length = 'ang'
 time = 'fs'
 mass='hau'
 /
&calculation
 processing = 'scf'
 post_processing='forces'
 post_processing_dir = 'scf'
 /
&element
 ne = 1
 symbol(1) = 'Cr'
 q(1) = 6.0
 q_d(1) = 5.0
 u_lcn(1) = 20.0000000000000000
 i_stoner_d(1) = 0.82
 xi_so_d(1) = 0.0
 /
&element_tb
 filename(1) = '$TBPARAM_DIR/cr_par_fcc_bcc_sc_gga_fl'
 /
&lattice
 v_factor = 2.
 v(1,:) = 1.000000000000000, 0.0000000000000000, 0.0000000000000000
 v(2,:) = 0.0000000000000000, 1.000000000000000, 0.0000000000000000
 v(3,:) = 0.0000000000000000, 0.0000000000000000, 1.0000000000000000
 /
&atom
 ns = 4
 na = 3
 ntag = 1
 stag(1) = 3
 tag(1) = 'Cr_trimer'
 pbc = 0, 0, 0
 r(1,:) = $dx, 0.0000000000000000, 0.0
 r(2,:) = 0.86602540378443864676,-0.5, 0.0
 r(3,:) = 0.86602540378443864676, 0.5, 0.0
 m_listing = 'by_atom'
 m_coord = 'spherical'
 m(1,:) = 3.1800000000000000, 0.0000000000000000, 0.0000000000000000
 m(2,:) = 3.1800000000000000, 90.000000000000000, 90.0000000000000000
 m(3,:) = 3.1800000000000000, 90.0000000000000000, 180.0000000000000000
 lambda_pen_listing= 'by_tag'
 lambda_pen(1) = 0.0
 m_coord = 'spherical'
 /
&mesh
 type = 'mp'
 gx = 1, 1, 1
 dx = 0, 0, 0
 /
&hamiltonian_tb
 m_penalization = 'r,theta,phi'
 /
&energy
 smearing = 'mv'
 degauss = 0.2
 /
&mixing
 alpha = 0.1
 /
&scf
 delta_en = 0.00001
 delta_q  = 0.00001
 verbose = .false.
 ni_max = 1500
 /
&forces
 computed=.true.
 /
EOF

# Run TBKOSTER
$BIN_DIR/TBKOSTER.x

a=$(echo "$dx*2.00" | bc -l)
fx=$(awk '/f\(1,:\)/ {gsub(",", ""); print $3; exit}' ./scf/out_log.txt)
en=$(awk '$1 == "en" {print $3; exit}' out_energy.txt)

if [ -z "$fx" ] || [ -z "$en" ]; then
  echo "ERROR: missing energy or force for dx= ${dx}" >&2
  exit 1
fi

printf '%s\t%s\t%s\n' "$a" "$fx" "$en" >> Etot_vs_forces.dat

cp ./scf/out_log.txt "./scf/out_log${dx}.txt"

done
