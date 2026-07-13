RUN_DIR:=$(shell pwd)
ROOT_DIR:=$(RUN_DIR)/..
$(info RUN_DIR is $(RUN_DIR))
SHELL:=/bin/bash
verdi_waves_CFG := $(RUN_DIR)/verdi_waves.tcl

# ============================================
# TEST SELECTION
# ============================================
# Override on the command line, e.g.:
#   make run TESTNAME=algn_test_smoke
TESTNAME ?= apb_test_reg_access

# ============================================
# UVM SELECTION
# ============================================
# VCS ships its own UVM under $VCS_HOME/etc/uvm-1.2 (or uvm-1.1, vendor-dependent).
# -ntb_opts pulls in the right -y/+incdir/uvm_pkg automatically — this is what
# was missing before and caused the "Package not defined: uvm_pkg" /
# "uvm_macros.svh cannot be opened" errors.
#
# Override on the command line if your site uses a different UVM version or a
# standalone Accellera UVM install instead, e.g.:
#   make run UVM_OPTS="-ntb_opts uvm-1.1"
#   make run UVM_OPTS="-ntb_opts uvm +incdir+$(UVM_HOME)/src $(UVM_HOME)/src/uvm_pkg.sv"
UVM_OPTS ?= -ntb_opts uvm-1.2

# ============================================
# COVERAGE SWITCH  (this is the main control)
# ============================================
# COV=0 (default): plain compile/run, no coverage, no assertion-coverage overhead.
# COV=1          : adds -cm / -assert / urg reporting to every target below.
#
# Usage:
#   make all                  -> no coverage
#   make all COV=1            -> with coverage
#   make run TESTNAME=foo COV=1
COV ?= 0

# Functional + code coverage metrics collected at compile time.
COV_CM        := line+fsm+tgl+branch+assert+cond
COV_CM_DIR    := ./coverage.vdb
COV_CM_NAME   := run_$(shell date +%Y%m%d_%H%M%S)

# Optional exclusion/waiver file (e.g. for known-unreachable bins or
# assertions). Only applied if the file actually exists at this path, so
# this is a no-op until you create one.
COV_EXCL_FILE := $(RUN_DIR)/coverage.el

# Assertion-specific compile-time controls:
#  -assert enable_diag        : verbose pass/fail diagnostic messages
#  -assert vpi                : VPI access to assertions (needed for Verdi's
#                                assertion debug / schematic / coverage view)
#  -assert assert_count       : enables per-assertion pass/fail/attempt
#                                counting used by the assert URG report
#  -assert global_finish=log  : log a $finish triggered by an assertion
#                                instead of silently killing the run
ASSERT_COMPILE_OPTS := -assert enable_diag -assert vpi -assert assert_count -assert global_finish=log

# Assertion-specific runtime controls:
#  -assert nopostproc : skip the (often unnecessary) postprocessing pass,
#                        keeping turnaround fast even with vpi/diag enabled
ASSERT_RUN_OPTS := -assert nopostproc

ifeq ($(COV),1)
  COMPILE_COV_OPTS := -cm $(COV_CM) -cm_dir $(COV_CM_DIR) -cm_cond allops \
                       +define+SVA_DUMP \
                       $(ASSERT_COMPILE_OPTS) \
                       $(if $(wildcard $(COV_EXCL_FILE)),-cm_hier $(COV_EXCL_FILE),)
  RUN_COV_OPTS     := -cm $(COV_CM) -cm_dir $(COV_CM_DIR) -cm_name $(COV_CM_NAME) \
                       $(ASSERT_RUN_OPTS) \
                       +fsdb+sva_success +fsdb+sva_failure +fsdb+sva_disable
  COMPILE_LOG      := compile_cov.log
  RUN_LOG          := run_cov.log
else
  COMPILE_COV_OPTS :=
  RUN_COV_OPTS     :=
  COMPILE_LOG      := compile.log
  RUN_LOG          := run.log
endif

# ============================================
# DEFAULT FLOW
# ============================================
# Coverage report/open_cov_verdi are skipped automatically when COV=0
# (see the guarded recipes below), so `all` is safe to run either way.
all: clean compile run coverage_report openwave open_cov_verdi

# ============================================
# KILL EXISTING DVE/VERDI WINDOWS
kill_wave:
	@echo "========================================="
	@echo "Killing existing DVE/Verdi processes..."
	@echo "========================================="
	@-killall -9 dve 2>/dev/null || true
	@-killall -9 verdi 2>/dev/null || true
	@-killall -9 dve.bin 2>/dev/null || true
	@-killall -9 verdi.bin 2>/dev/null || true
	@-pkill -9 -f "dve" 2>/dev/null || true
	@-pkill -9 -f "verdi" 2>/dev/null || true
	@sleep 2
	@echo "Old wave viewers terminated."
	@echo ""
# ============================================
# CLEAN — PRESERVE CONFIG FILES
# ============================================
clean:
	@echo "========================================="
	@echo "Cleaning run directory..."
	@echo "========================================="
	@cd $(RUN_DIR) && find . -maxdepth 1 \
	! -name "Makefile" \
	! -name "." \
	! -name "dve.tcl" \
	! -name "verdi_waves.tcl" \
	! -name "novas.conf" \
	! -name "novas.rc" \
	! -name "novas_autosave" \
	! -name "novas_autosave.ses" \
	! -name "*.ses" \
	! -name "AutoSaveSignal.rc" \
	! -name "AutoSaveSignal.rc.bak" \
	-exec rm -rf {} +
	@echo "Cleaned. Preserved: Makefile, dve.tcl, verdi_waves.tcl, novas.conf, novas.rc, *.ses, AutoSaveSignal.rc"
	@echo ""

compile:
ifeq ($(COV),1)
	@echo "========================================="
	@echo "Starting VCS compilation WITH coverage + SVA..."
	@echo "========================================="
else
	@echo "========================================="
	@echo "Starting VCS compilation (NO coverage)..."
	@echo "========================================="
endif
	export ROOT_DIR=$(ROOT_DIR); \
	vcs -file $(ROOT_DIR)/files.f \
	-sverilog -lca -kdb -debug_access+all -full64 \
	$(UVM_OPTS) \
	-timescale=1ns/1ps +vcs+flush+all +vc +v2k \
	+define+FSDB \
	+memcbk \
	$(COMPILE_COV_OPTS) \
	-l $(COMPILE_LOG)
	@echo "Compilation complete."
	@echo ""
# ============================================
# RUN — single target, coverage-aware via COV
# ============================================
run:
ifeq ($(COV),1)
	@echo "========================================="
	@echo "Running simulation WITH coverage + SVA..."
	@echo "Test: $(TESTNAME)"
	@echo "========================================="
else
	@echo "========================================="
	@echo "Running simulation (NO coverage)..."
	@echo "Test: $(TESTNAME)"
	@echo "========================================="
endif
ifdef GUI
	@echo "Running with GUI (Verdi)..."
	./simv -gui=verdi -l $(RUN_LOG) +UVM_TESTNAME=$(TESTNAME) +ntb_random_seed_automatic $(RUN_COV_OPTS)
else
	./simv -l $(RUN_LOG) +UVM_TESTNAME=$(TESTNAME) +ntb_random_seed_automatic $(RUN_COV_OPTS)
endif
	@echo "Simulation complete."
	@echo ""

# ============================================
# COVERAGE REPORT (URG — per metric incl. functional)
# Automatically skipped when COV=0 (nothing to report).
# ============================================
coverage_report:
ifeq ($(COV),1)
	@echo "========================================="
	@echo "Generating URG coverage + assertion reports..."
	@echo "========================================="
	@if [ ! -d $(COV_CM_DIR) ]; then \
		echo "ERROR: No coverage DB found at $(COV_CM_DIR)."; \
		echo "       Run 'make run COV=1' first."; \
		exit 1; \
	fi
	@mkdir -p ./cov_report
	@echo "--- LINE coverage ---"
	@urg -dir $(COV_CM_DIR) -metric line   -format both -report ./cov_report/line   -log ./cov_report/line.log
	@echo "--- TOGGLE coverage ---"
	@urg -dir $(COV_CM_DIR) -metric tgl    -format both -report ./cov_report/tgl    -log ./cov_report/tgl.log
	@echo "--- FSM coverage ---"
	@urg -dir $(COV_CM_DIR) -metric fsm    -format both -report ./cov_report/fsm    -log ./cov_report/fsm.log
	@echo "--- BRANCH coverage ---"
	@urg -dir $(COV_CM_DIR) -metric branch -format both -report ./cov_report/branch -log ./cov_report/branch.log
	@echo "--- CONDITION coverage ---"
	@urg -dir $(COV_CM_DIR) -metric cond   -format both -report ./cov_report/cond   -log ./cov_report/cond.log
	@echo "--- FUNCTIONAL (Covergroup) coverage ---"
	@urg -dir $(COV_CM_DIR) -metric group  -format both -report ./cov_report/group  -log ./cov_report/group.log
	@echo "--- ASSERTION (SVA/cover property) coverage ---"
	@urg -dir $(COV_CM_DIR) -metric assert -format both -show summary -report ./cov_report/assert -log ./cov_report/assert.log
	@echo "--- COMBINED dashboard (all metrics) ---"
	@urg -dir $(COV_CM_DIR) -format both -report ./cov_report/all -log ./cov_report/all.log
	@echo ""
	@echo "--- Assertion pass/fail summary (from $(RUN_LOG)) ---"
	@if [ -f ./$(RUN_LOG) ]; then \
		grep -iE "assert.*(fail|pass|error)" ./$(RUN_LOG) | tail -20 || echo "  (no assertion lines matched in $(RUN_LOG))"; \
	else \
		echo "  $(RUN_LOG) not found - run 'make run COV=1' first."; \
	fi
	@echo ""
	@echo "========================================="
	@echo "Coverage reports generated under ./cov_report/:"
	@echo "  line/dashboard.html   — Line coverage"
	@echo "  tgl/dashboard.html    — Toggle coverage"
	@echo "  fsm/dashboard.html    — FSM coverage"
	@echo "  branch/dashboard.html — Branch coverage"
	@echo "  cond/dashboard.html   — Condition coverage"
	@echo "  group/dashboard.html  — Functional (covergroup) coverage"
	@echo "  assert/dashboard.html — Assertion/SVA coverage (with summary)"
	@echo "  all/dashboard.html    — Combined dashboard, all metrics"
	@echo "========================================="
	@echo ""
else
	@echo "Skipping coverage report (COV=0). Use 'make coverage_report COV=1' after a COV=1 run."
endif

# ============================================
# OPEN WAVE VIEWER (Verdi with -play)
# ============================================
openwave: kill_wave
	@echo "========================================="
	@echo "Opening wave viewer with Verdi..."
	@echo "========================================="
	@# Convert VCD/VPD if needed
	@if [ -f ./waves.vcd ] && [ ! -f ./waves.fsdb ]; then \
		echo "Converting VCD to FSDB..."; \
		vcd2fsdb ./waves.vcd -o ./waves.fsdb; \
	elif [ -f ./vcdplus.vpd ] && [ ! -f ./waves.fsdb ]; then \
		echo "Converting VPD to FSDB..."; \
		vpd2fsdb ./vcdplus.vpd -o ./waves.fsdb; \
	fi
	@# Launch Verdi with -play
	@if [ -f ./waves.fsdb ]; then \
		if [ -f $(verdi_waves_CFG) ]; then \
			echo "Loading wave configuration: $(verdi_waves_CFG)"; \
			verdi -ssf ./waves.fsdb -2001 -play $(verdi_waves_CFG) & \
		else \
			echo "Warning: $(verdi_waves_CFG) not found. Opening without wave config."; \
			verdi -ssf ./waves.fsdb -2001 & \
		fi \
	else \
		echo "No waveform file found. Run simulation first."; \
		exit 1; \
	fi
	@echo "Verdi launched."
	@echo "========================================="
	@echo ""

# ============================================
# OPEN VERDI COVERAGE PANEL
# Automatically skipped when COV=0 (nothing to show).
# ============================================
open_cov_verdi: kill_wave
ifeq ($(COV),1)
	@echo "========================================="
	@echo "Opening Verdi Coverage Panel..."
	@echo "========================================="
	@if [ -d $(COV_CM_DIR) ]; then \
		verdi -cov -covdir $(COV_CM_DIR) & \
	else \
		echo "No coverage database found. Run simulation with coverage first."; \
		exit 1; \
	fi
	@echo "Verdi Coverage Panel launched."
	@echo "========================================="
	@echo ""
else
	@echo "Skipping coverage viewer (COV=0)."
endif

# ============================================
# STANDALONE COMBINATIONS
# ============================================
comp: clean compile
comp_run: clean compile run
sim: clean compile run coverage_report

waves: kill_wave
	@if [ -f ./waves.fsdb ]; then \
		if [ -f $(verdi_waves_CFG) ]; then \
			verdi -ssf ./waves.fsdb -2001 -play $(verdi_waves_CFG) & \
		else \
			verdi -ssf ./waves.fsdb -2001 & \
		fi \
	elif [ -f ./waves.vcd ]; then \
		vcd2fsdb ./waves.vcd -o ./waves.fsdb; \
		verdi -ssf ./waves.fsdb -2001 -play $(verdi_waves_CFG) & \
	elif [ -f ./vcdplus.vpd ]; then \
		vpd2fsdb ./vcdplus.vpd -o ./waves.fsdb; \
		verdi -ssf ./waves.fsdb -2001 -play $(verdi_waves_CFG) & \
	else \
		echo "No waveform file found. Run simulation first."; \
	fi

cov_verdi: kill_wave
	@if [ -d $(COV_CM_DIR) ]; then \
		verdi -cov -covdir $(COV_CM_DIR) & \
	else \
		echo "No coverage database found. Run with COV=1 first."; \
	fi

viewers: kill_wave openwave open_cov_verdi

verdi_gui:
	@$(MAKE) clean compile GUI=1
	@echo "Running with Verdi GUI..."
	@echo "Test: $(TESTNAME)"
	$(MAKE) run GUI=1

# ============================================
# PER-METRIC STANDALONE REPORT TARGETS
# (assume a COV=1 run has already populated $(COV_CM_DIR))
# ============================================
coverage_line:
	@mkdir -p ./cov_report
	@urg -dir $(COV_CM_DIR) -metric line   -format both -report ./cov_report/line   -log ./cov_report/line.log
	@echo "Line coverage report: ./cov_report/line/dashboard.html"

coverage_tgl:
	@mkdir -p ./cov_report
	@urg -dir $(COV_CM_DIR) -metric tgl    -format both -report ./cov_report/tgl    -log ./cov_report/tgl.log
	@echo "Toggle coverage report: ./cov_report/tgl/dashboard.html"

coverage_fsm:
	@mkdir -p ./cov_report
	@urg -dir $(COV_CM_DIR) -metric fsm    -format both -report ./cov_report/fsm    -log ./cov_report/fsm.log
	@echo "FSM coverage report: ./cov_report/fsm/dashboard.html"

coverage_branch:
	@mkdir -p ./cov_report
	@urg -dir $(COV_CM_DIR) -metric branch -format both -report ./cov_report/branch -log ./cov_report/branch.log
	@echo "Branch coverage report: ./cov_report/branch/dashboard.html"

coverage_cond:
	@mkdir -p ./cov_report
	@urg -dir $(COV_CM_DIR) -metric cond   -format both -report ./cov_report/cond   -log ./cov_report/cond.log
	@echo "Condition coverage report: ./cov_report/cond/dashboard.html"

coverage_group:
	@mkdir -p ./cov_report
	@urg -dir $(COV_CM_DIR) -metric group  -format both -report ./cov_report/group  -log ./cov_report/group.log
	@echo "Functional (covergroup) report: ./cov_report/group/dashboard.html"

coverage_assert:
	@mkdir -p ./cov_report
	@urg -dir $(COV_CM_DIR) -metric assert -format both -report ./cov_report/assert -log ./cov_report/assert.log
	@echo "Assertion/SVA report: ./cov_report/assert/dashboard.html"

coverage_html:
	@mkdir -p ./cov_report
	@urg -dir $(COV_CM_DIR) -format both -report ./cov_report/all -log ./cov_report/all.log
	@echo "Combined HTML report: ./cov_report/all/dashboard.html"

# ============================================
# UTILITIES
# ============================================
vcd2fsdb:
	@if [ -f ./waves.vcd ]; then \
		vcd2fsdb ./waves.vcd -o ./waves.fsdb; \
		echo "Conversion complete: waves.fsdb created"; \
	else \
		echo "No waves.vcd found"; \
	fi

verdi_waves:
	@if [ -f ./waves.fsdb ]; then \
		verdi -ssf ./waves.fsdb -2001 & \
	else \
		echo "No waves.fsdb found."; \
	fi

verdi_waves_cfg: kill_wave
	@if [ -f ./waves.fsdb ]; then \
		verdi -ssf ./waves.fsdb -2001 -play $(verdi_waves_CFG) & \
	else \
		echo "No waves.fsdb found."; \
	fi

# ============================================
# BACKWARD-COMPATIBLE ALIASES
# (in case scripts/muscle memory still call the old *_cov names —
#  these just force COV=1 and forward to the unified targets)
# ============================================
all_cov:
	@$(MAKE) all COV=1

compile_cov:
	@$(MAKE) compile COV=1

run_cov:
	@$(MAKE) run COV=1

comp_cov:
	@$(MAKE) comp COV=1

comp_run_cov:
	@$(MAKE) comp_run COV=1

sim_cov:
	@$(MAKE) sim COV=1

verdi_gui_cov:
	@$(MAKE) verdi_gui COV=1


# ============================================
# COMPILE + RUN + OPEN VERDI (no wave config)
# ============================================
verdi_noplay: clean compile run
	@echo "========================================="
	@echo "Opening Verdi without wave config..."
	@echo "========================================="
	@if [ -f ./waves.fsdb ]; then \
		verdi -ssf ./waves.fsdb -2001 & \
	elif [ -f ./waves.vcd ]; then \
		vcd2fsdb ./waves.vcd -o ./waves.fsdb; \
		verdi -ssf ./waves.fsdb -2001 & \
	elif [ -f ./vcdplus.vpd ]; then \
		vpd2fsdb ./vcdplus.vpd -o ./waves.fsdb; \
		verdi -ssf ./waves.fsdb -2001 & \
	else \
		echo "No waveform file found. Run simulation first."; \
		exit 1; \
	fi
	@echo "Verdi launched (no wave config loaded)."
	@echo "========================================="



# ============================================
# HELP
# ============================================
help:
	@echo "========================================="
	@echo "Available Targets  (COV=0 default, pass COV=1 for coverage)"
	@echo "========================================="
	@echo " TEST SELECTION:"
	@echo "   TESTNAME=<name>   UVM test to run (default: $(TESTNAME))"
	@echo "   COV=0|1           Toggle coverage + SVA + urg reporting (default: 0)"
	@echo "   GUI=1             Launch simv with the Verdi GUI"
	@echo "   UVM_OPTS=...      Override UVM hookup (default: $(UVM_OPTS))"
	@echo ""
	@echo "   Examples:"
	@echo "     make all                          # no coverage"
	@echo "     make all COV=1                     # with coverage + reports + cov viewer"
	@echo "     make run TESTNAME=algn_test_smoke COV=1"
	@echo "     make verdi_gui TESTNAME=algn_test_reg_access"
	@echo ""
	@echo " CORE FLOW (coverage-aware via COV):"
	@echo "   all            : clean + compile + run + coverage_report + openwave + open_cov_verdi"
	@echo "   compile        : VCS compile"
	@echo "   run            : Run simulation"
	@echo "   coverage_report: urg reports (no-op if COV=0)"
	@echo "   comp           : clean + compile"
	@echo "   comp_run       : clean + compile + run"
	@echo "   sim            : clean + compile + run + coverage_report"
	@echo "   verdi_gui      : clean + compile + run, with Verdi GUI"
	@echo ""
	@echo " VIEWERS:"
	@echo "   openwave       : Open Verdi wave viewer"
	@echo "   open_cov_verdi : Open Verdi Coverage Panel (no-op if COV=0)"
	@echo "   viewers        : Open both"
	@echo ""
	@echo " PER-METRIC REPORTS (after a COV=1 run):"
	@echo "   coverage_line / coverage_tgl / coverage_fsm / coverage_branch / coverage_cond"
	@echo "   coverage_group / coverage_assert / coverage_html"
	@echo ""
	@echo " ASSERTIONS (active automatically when COV=1):"
	@echo "   - compile: -assert enable_diag/vpi/assert_count/global_finish=log"
	@echo "   - run:     -assert nopostproc, +fsdb+sva_success/failure/disable"
	@echo "   - +define+SVA_DUMP is set so tb code can gate fsdbDumpSVA() calls on COV"
	@echo "   - coverage_report prints a quick pass/fail grep from the run log too"
	@echo ""
	@echo " UTILITIES:"
	@echo "   clean          : Clean run directory (preserves Makefile/tcl/session configs)"
	@echo "   kill_wave      : Kill all Verdi/DVE viewers"
	@echo "   vcd2fsdb       : Convert waves.vcd -> waves.fsdb"
	@echo ""
	@echo " OLD NAMES STILL WORK (forward to COV=1 automatically):"
	@echo "   all_cov, compile_cov, run_cov, comp_cov, comp_run_cov, sim_cov, verdi_gui_cov"
	@echo "========================================="

.PHONY: all kill_wave clean compile run coverage_report openwave open_cov_verdi \
        comp comp_run sim waves cov_verdi viewers verdi_gui \
        coverage_line coverage_tgl coverage_fsm coverage_branch coverage_cond coverage_group coverage_assert coverage_html \
        vcd2fsdb verdi_waves verdi_waves_cfg \
        all_cov compile_cov run_cov comp_cov comp_run_cov sim_cov verdi_gui_cov \
        help
