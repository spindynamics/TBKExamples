#!/usr/bin/env python3
import os
import subprocess
import glob
# --- Settings from environment_variables ---
os.environ["LC_ALL"] = "C"
TBKOSTER_ROOT = "/home/araven/work/TBKOSTER"
BIN_DIR = os.path.join(TBKOSTER_ROOT, "build/bin")
TBPARAM_DIR = os.path.join(TBKOSTER_ROOT, "tb_parameters")
def run_example():
    # Replicate: cd `echo $0 | sed 's/\(.*\)\/.*/\1/'`
    script_dir = os.path.dirname(os.path.abspath(__file__))
    os.chdir(script_dir)
    
    example_dir = os.getcwd()
    print(f"\n{example_dir} : starting\n")
    print("This example shows how to use TBKOSTER.x to calculate the total energy vs a of Ptfcc\n")
    # 1. Cleanup: rm -f *.dat *.txt *.gnuplot *.png
    for pattern in ["*.dat", "*.txt", "*.gnuplot", "*.png"]:
        for f in glob.glob(pattern):
            try:
                os.remove(f)
            except OSError:
                pass
    # 2. Initialize data file
    with open("Etot_vs_a.dat", "w") as dat_file:
        dat_file.write("#  a   Etot\n")
    # 3. Loop through lattice parameters
    lattice_params = ["3.80", "3.82", "3.84", "3.86", "3.88", "3.90", "3.92", "3.94", "3.96", "3.98", "4.00"]
    for a in lattice_params:
        # Create in_master.txt
        in_master_content = f"""    &calculation
    processing = 'scf'
    /
    &units
    length = 'ang'
    energy = 'ev'
    time = 'fs'
    mass = 'hau'
    /
    &element
    ne = 1
    symbol(1) = 'Pt'
    u_lcn(1) = 20
    /
    &element_tb
    filename(1) = '{TBPARAM_DIR}/pt_par_fcc_bcc_sc_lda_fl'
    /
    &lattice
    v_factor = {a}
    v(1,:) = 0.0 0.5 0.5
    v(2,:) = 0.5 0.0 0.5
    v(3,:) = 0.5 0.5 0.0
    /
    &atom
    ns = 1
    na = 1
    ntag = 1
    tag(1) = 'Pt'
    stag(1) = 1
    pbc = 5, 5, 5
    r_coord = 'direct'
    r(1,:) = 0.0, 0.0, 0.0
    /
    &mesh
    type = 'mp'
    gx = 10, 10, 10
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
    delta_en = 0.0001
    delta_q = 0.0001
    verbose = .false.
    ni_max = 200
    /
"""
        with open("in_master.txt", "w") as f:
            f.write(in_master_content)
        # Run TBKOSTER.x
        executable = os.path.join(BIN_DIR, "TBKOSTER.x")
        try:
            subprocess.run([executable], check=True, capture_output=True, text=True)
        except subprocess.CalledProcessError as e:
            print(f"Error executing {executable} for a={a}: {e}")
            continue
        except FileNotFoundError:
            print(f"Executable not found: {executable}")
            return
        # Extract Energy
        energy = None
        if os.path.exists("out_energy.txt"):
            with open("out_energy.txt", "r") as f:
                for line in f:
                    if "en =" in line:
                        energy = line.split("=")[1].strip()
                        break
        
        if energy:
            with open("Etot_vs_a.dat", "a") as dat_file:
                dat_file.write(f"{a} {energy}\n")
        else:
            print(f"Warning: 'en =' not found in out_energy.txt for a={a}")
    # 4. Display Results (Gnuplot logic)
    gnuplot_check = subprocess.run(["which", "gnuplot"], capture_output=True)
    if gnuplot_check.returncode != 0:
        print("The gnuplot command could not be found. Please install gnuplot.")
    else:
        gnuplot_script = """\tset encoding utf8
\tset xlabel "Lattice Parameter (ang)"
\tset ylabel "Energy (eV)"
\tset terminal png
\tset output "Etot_vs_a.png"
\tplot 'Etot_vs_a.dat' w lines lw 2
"""
        with open("Etot_vs_a.gnuplot", "w") as f:
            f.write(gnuplot_script)
        
        subprocess.run(["gnuplot", "Etot_vs_a.gnuplot"])
        print("Results plotted to Etot_vs_a.png")
if __name__ == "__main__":
    run_example()
