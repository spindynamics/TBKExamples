SHELL:=bash
.ONESHELL:
.NOTPARALLEL:

# paths are taken from the repository-wide environment_variables file
ENV_FILE:=../../../environment_variables
TBKOSTER_ROOT_DIRECTORY:=$(shell . $(ENV_FILE) && printf '%s' "$$TBKOSTER_ROOT")
BIN_DIR:=$(shell . $(ENV_FILE) && printf '%s' "$$BIN_DIR")
TBPARAM_DIR:=$(shell . $(ENV_FILE) && printf '%s' "$$TBPARAM_DIR")
TBKOSTER_COMMAND:=$(BIN_DIR)/TBKOSTER.x

# final geometry and force of the last run
get_r = $(shell awk '/r\(1,:\)/ {gsub(",", ""); line=$$3" "$$4" "$$5} END {print line}' out_md.txt 2>/dev/null)
get_f = $(shell awk '/f\(1,:\)/ {gsub(",", ""); line=$$3" "$$4" "$$5} END {print line}' out_log.txt 2>/dev/null)

# verbose=.true. writes per-step output into md/ and scf/, so those
# directories must exist before TBKOSTER runs.
define generate_file =
cat > in_master.txt << EOF
&calculation
processing = 'md'
post_processing= 'none'
post_processing_dir= ''
/
&units
length='ang'
energy='ev'
time='fs'
mass='g/mol'
/
&element
ne=1
symbol(1)='Pt'
/
&element_tb
filename(1) = '$(TBPARAM_DIR)/pt_par_fcc_bcc_sc_lda_fl'
/
&lattice
v_factor = 2.0
v(1,:) = 1, 0, 0
v(2,:) = 0, 1, 0
v(3,:) = 0, 0, 1
/
&atom
ns = 1
na = 2
ntag = 1
tag(1)='Pt'
stag(1)= 2
pbc = 0, 0, 0
r_coord='direct'
 r(1,:) =      0.0000000     0.0000000    -0.50000000
 r(2,:) =      0.0000000     0.0000000     0.5000000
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
ni_max= 1500
/
&forces
computed=.true.
/
&md
ensemble='nvt'
t_i=0
t_f=10
dt=0.01
verbose=.true.
gamma=10.0
temperature=0.0
/
EOF
endef

.PHONY: in_master run report verify clean help

in_master:
	$(call generate_file)

run: in_master
	@mkdir -p md scf
	@$(TBKOSTER_COMMAND)

report:
	@$(info final r(1,:) = $(get_r))
	@$(info final f(1,:) = $(get_f))

verify:
	@$(info TBKOSTER_ROOT_DIRECTORY is [$(TBKOSTER_ROOT_DIRECTORY)])
	@$(info TBKOSTER_COMMAND is [$(TBKOSTER_COMMAND)])
	@$(info TBPARAM_DIR is [$(TBPARAM_DIR)])

clean:
	@rm -rf out* in_master* md scf

help:
	@$(info example 08:)
	@$(info Molecular Dynamics for Pt dimer)
