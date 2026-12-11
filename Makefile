#=====================================================================
# Toaster Controller Verification Environment Makefile (Synopsys VCS)
# Location : <project_root>/Makefile
# Layout   : ../src/design | ../src/testbench | ./sim
#=====================================================================

SHELL          := /bin/bash
ENV_SETUP      := source /fetools/synopsys/source/source.sh > /dev/null 2>&1 || true

# ---- Directories ----------------------------------------------------
# All VCS compile/sim commands execute inside $(SIM_DIR) so every log,
# binary, coverage DB, and dump stays cleanly in ./sim.
SIM_DIR        := ./sim
SRC_DIR        := ../src
RTL_DIR        := $(SRC_DIR)/design
TB_DIR         := $(SRC_DIR)/testbench

# ---- Config ---------------------------------------------------------
# Default single test to run
TEST           ?= base_test
TEST_ID        ?=
SEED           ?=
BASE_SEED      ?= 1000
NUM_RUNS       ?= 1
UVM_VERBOSITY  ?= UVM_MEDIUM

# Test suites (add new tests here; sanity/corner/error sequences live in
# sanity_sequences.sv, corner_sequences.sv, and error_sequences.sv, and
# corresponding tests in sanity_test.sv, corner_tests.sv, error_tests.sv)
SANITY_TESTS   := base_test \
                  bagel_test 

CORNER_TESTS   := 

ERROR_TESTS    := 

ALL_TESTS      := base_test $(SANITY_TESTS) $(CORNER_TESTS) $(ERROR_TESTS)

# Tests executed by _regress (overridden by the suite targets)
TESTLIST       ?= $(ALL_TESTS)

# Set to 1 to also generate an HTML report for every individual run
PER_RUN_REPORT ?= 0

# Optional runtime plusargs forwarded to ./vsim
PLUSARGS       = $(if $(TEST_ID),+TEST_ID=$(TEST_ID))

# Include directories (paths relative to ./sim)
INCDIRS        := +incdir+$(RTL_DIR) \
                  +incdir+$(TB_DIR) \
                  +incdir+$(TB_DIR)/globals \
                  +incdir+$(TB_DIR)/interface \
                  +incdir+$(TB_DIR)/agents \
                  +incdir+$(TB_DIR)/agents/toaster_agent \
                  +incdir+$(TB_DIR)/agents/reset_agent \
                  +incdir+$(TB_DIR)/env \
                  +incdir+$(TB_DIR)/sequences \
                  +incdir+$(TB_DIR)/tests

# Source files (compilation order: design include -> tb include -> top)
FILES          := $(RTL_DIR)/design_inc.sv \
                  $(TB_DIR)/tb_inc.sv \
                  $(TB_DIR)/tb_top.sv

# Compile, License, and Coverage Flags
SIMV           := vsim
COV_CFG        := ../config.cfg
LIC_WAIT_OPT   := +vcs+lic+wait
LIC_QUEUE_OPT  := -licqueue
CM_OPTS        := -cm line+cond+fsm+tgl+branch+assert
VCS_CMD        := vcs -full64 -sverilog -ntb_opts uvm-1.2 -timescale=1ns/1ps \
                  -debug_access+all -kdb -lca -assert enable_diag \
                  $(INCDIRS) $(CM_OPTS) -cm_hier $(COV_CFG) -o ./$(SIMV)

# Compile-time (design) coverage DB, inside ./sim
DESIGN_VDB     ?= $(SIMV).vdb

# Single-test runs (make run TEST=...): ./sim/single_runs/<TEST>/
SINGLE_ROOT    ?= single_runs

# Regression layout (inside ./sim):
#   regression_cm/runs/<test>_run<i>/simv.vdb
#   regression_cm/runs/<test>_run<i>/<test>_run<i>.log
#   regression_cm/merged/simv.vdb
#   regression_cm/merged/report/dashboard.html
REGR_ROOT        ?= regression_cm
REGR_RUNS_DIR    = $(REGR_ROOT)/runs
REGR_MERGED_DIR  = $(REGR_ROOT)/merged
REGR_MERGED      = $(REGR_MERGED_DIR)/simv
REGR_REPORT      = $(REGR_MERGED_DIR)/report

.PHONY: all compile run sanity corner error regression _regress \
        merge_regression cov clean_regression clean help

all: compile run

# ---- Compile ----------------------------------------------------------
compile:
	@mkdir -p $(SIM_DIR)
	$(ENV_SETUP); \
	cd $(SIM_DIR) && $(VCS_CMD) $(FILES) -l compile.log

# ---- Run a single, arbitrary test on demand -----------------------------
# Usage: make run TEST=normal_toast_test
#        make run TEST=base_test TEST_ID=TC_01
#        make run TEST=bagel_mode_test SEED=12345 UVM_VERBOSITY=UVM_HIGH
# Output: sim/single_runs/<TEST>/simv.vdb, <TEST>.log, assert.report, report/
run:
ifndef TEST
	$(error Usage: make run TEST=<test_name> [SEED=<n>])
endif
	@rm -rf $(SIM_DIR)/$(SINGLE_ROOT)/$(TEST)
	@mkdir -p $(SIM_DIR)/$(SINGLE_ROOT)/$(TEST)
	$(ENV_SETUP); \
	cd $(SIM_DIR) && ./$(SIMV) $(LIC_WAIT_OPT) $(CM_OPTS) -cm_dir $(SINGLE_ROOT)/$(TEST)/simv.vdb \
		-assert report $(SINGLE_ROOT)/$(TEST)/assert.report -assert success \
		+UVM_TESTNAME=$(TEST) +UVM_VERBOSITY=$(UVM_VERBOSITY) \
		$(PLUSARGS) \
		$(if $(SEED),+ntb_random_seed=$(SEED),+ntb_random_seed_automatic) \
		-l $(SINGLE_ROOT)/$(TEST)/$(TEST).log
	$(ENV_SETUP); \
	cd $(SIM_DIR) && urg -dir $(DESIGN_VDB) $(SINGLE_ROOT)/$(TEST)/simv.vdb \
		-report $(SINGLE_ROOT)/$(TEST)/report
	@echo ">>> Log            : $(SIM_DIR)/$(SINGLE_ROOT)/$(TEST)/$(TEST).log"
	@echo ">>> Assert report  : $(SIM_DIR)/$(SINGLE_ROOT)/$(TEST)/assert.report"
	@echo ">>> Coverage DB    : $(SIM_DIR)/$(SINGLE_ROOT)/$(TEST)/simv.vdb"
	@echo ">>> Coverage report: $(SIM_DIR)/$(SINGLE_ROOT)/$(TEST)/report/dashboard.html"

# ---- Suite shortcuts (each gets its own merged coverage report) ----------
# Output: sim/regression_cm/<suite>/{runs,merged}
sanity: compile
	@$(MAKE) --no-print-directory _regress TESTLIST="$(SANITY_TESTS)" REGR_ROOT=regression_cm/sanity

corner: compile
	@$(MAKE) --no-print-directory _regress TESTLIST="$(CORNER_TESTS)" REGR_ROOT=regression_cm/corner

error: compile
	@$(MAKE) --no-print-directory _regress TESTLIST="$(ERROR_TESTS)" REGR_ROOT=regression_cm/error

# ---- Full regression: every test in ALL_TESTS, NUM_RUNS times each -------
regression: compile
	@$(MAKE) --no-print-directory _regress TESTLIST="$(ALL_TESTS)" REGR_ROOT=regression_cm

# ---- Regression engine: run every test in TESTLIST, NUM_RUNS times each --
_regress:
	@mkdir -p $(SIM_DIR)/$(REGR_RUNS_DIR)
	@rm -f $(SIM_DIR)/$(REGR_ROOT)/vdb_list.txt $(SIM_DIR)/$(REGR_ROOT)/failed_runs.txt
	@$(ENV_SETUP); \
	cd $(SIM_DIR) && \
	t_idx=0; \
	for t in $(TESTLIST); do \
		t_idx=$$((t_idx + 1)); \
		for i in $$(seq 1 $(NUM_RUNS)); do \
			run_dir=$(REGR_RUNS_DIR)/$${t}_run$${i}; \
			vdb=$$run_dir/simv.vdb; \
			log=$$run_dir/$${t}_run$${i}.log; \
			assert_rpt=$$run_dir/assert.report; \
			cur_seed=$$(( $(BASE_SEED) + (t_idx * 1000) + i )); \
			rm -rf $$run_dir; \
			mkdir -p $$run_dir; \
			echo ">>> Running $$t (run $$i/$(NUM_RUNS), seed=$$cur_seed) -> $(SIM_DIR)/$$run_dir"; \
			./$(SIMV) $(LIC_WAIT_OPT) $(CM_OPTS) -cm_dir $$vdb \
				-assert report $$assert_rpt -assert success \
				+UVM_TESTNAME=$$t +UVM_VERBOSITY=$(UVM_VERBOSITY) \
				+ntb_random_seed=$$cur_seed \
				$(PLUSARGS) \
				-l $$log; \
			status=$$?; \
			if grep -qE "UVM_FATAL *: *[1-9]|UVM_ERROR *: *[1-9]|\\] FAIL \\||failed at" $$log 2>/dev/null; then \
				status=1; \
			fi; \
			if [ $$status -ne 0 ]; then \
				echo "$$t run $$i (seed=$$cur_seed, exit=$$status) -> $$log" >> $(REGR_ROOT)/failed_runs.txt; \
				echo "!!! $$t run $$i FAILED - see $(SIM_DIR)/$$log (coverage still merged if a vdb exists)"; \
			fi; \
			if [ -d $$vdb ] && [ -n "$$(ls -A $$vdb 2>/dev/null)" ]; then \
				echo $$vdb >> $(REGR_ROOT)/vdb_list.txt; \
			else \
				echo "!!! $$t run $$i produced no coverage DB - nothing to merge for this run"; \
				echo "$$t run $$i (seed=$$cur_seed, NO VDB) -> $$log" >> $(REGR_ROOT)/failed_runs.txt; \
			fi; \
			if [ "$(PER_RUN_REPORT)" = "1" ] && [ -d $$vdb ]; then \
				urg -dir $(DESIGN_VDB) $$vdb -report $$run_dir/report > /dev/null 2>&1; \
			fi; \
		done; \
	done
	@$(MAKE) --no-print-directory merge_regression REGR_ROOT=$(REGR_ROOT)

# ---- Merge coverage from every run that produced a vdb ------------------
merge_regression:
	@if [ ! -s $(SIM_DIR)/$(REGR_ROOT)/vdb_list.txt ]; then \
		echo "!!! No coverage DBs found to merge. Check per-run logs in $(SIM_DIR)/$(REGR_RUNS_DIR)."; \
		exit 1; \
	fi
	@echo ">>> Merging coverage from $$(wc -l < $(SIM_DIR)/$(REGR_ROOT)/vdb_list.txt) run(s) (failed runs included)..."
	@rm -rf $(SIM_DIR)/$(REGR_MERGED_DIR)
	@mkdir -p $(SIM_DIR)/$(REGR_MERGED_DIR)
	$(ENV_SETUP); \
	cd $(SIM_DIR) && urg -dir $(DESIGN_VDB) $$(cat $(REGR_ROOT)/vdb_list.txt) \
		-dbname $(REGR_MERGED) -report $(REGR_REPORT)
	@echo ">>> Merged coverage DB : $(SIM_DIR)/$(REGR_MERGED).vdb"
	@echo ">>> Merged HTML report : $(SIM_DIR)/$(REGR_REPORT)/dashboard.html"
	@if [ -s $(SIM_DIR)/$(REGR_ROOT)/failed_runs.txt ]; then \
		echo ">>> NOTE: $$(wc -l < $(SIM_DIR)/$(REGR_ROOT)/failed_runs.txt) run(s) failed - see $(SIM_DIR)/$(REGR_ROOT)/failed_runs.txt"; \
		echo ">>> Failing UVM messages:"; \
		grep -H "UVM_ERROR :\|UVM_FATAL :" $(SIM_DIR)/$(REGR_RUNS_DIR)/*/*.log || true; \
	fi

# ---- Merge every coverage DB found (single runs + regression runs) ------
# Output: sim/cov_merged/report/dashboard.html
cov:
	@$(ENV_SETUP); \
	cd $(SIM_DIR) && \
	vdbs=$$(ls -d $(SINGLE_ROOT)/*/simv.vdb regression_cm/runs/*/simv.vdb regression_cm/*/runs/*/simv.vdb 2>/dev/null); \
	if [ -z "$$vdbs" ]; then \
		echo "!!! No coverage DBs found. Run 'make run' or 'make regression' first."; \
		exit 1; \
	fi; \
	echo ">>> Merging $$(echo $$vdbs | wc -w) coverage DB(s)..."; \
	rm -rf cov_merged; mkdir -p cov_merged; \
	urg -dir $(DESIGN_VDB) $$vdbs -dbname cov_merged/simv -report cov_merged/report; \
	echo ">>> Merged HTML report : $(SIM_DIR)/cov_merged/report/dashboard.html"

# ---- Housekeeping -------------------------------------------------------
clean_regression:
	rm -rf $(SIM_DIR)/regression_cm $(SIM_DIR)/cov_merged

clean:
	@echo ">>> Cleaning $(SIM_DIR) (everything inside, incl. hidden files)"
	@if [ -d $(SIM_DIR) ]; then \
		find $(SIM_DIR) -mindepth 1 -maxdepth 1 -exec rm -rf {} +; \
	fi
	@rm -rf csrc simv.daidir vsim vsim.daidir vsim.vdb ucli.key vc_hdrs.h \
		urgReport DVEfiles verdiLog novas* *.vcd *.fsdb *.vpd

help:
	@echo "Usage (run from project root):"
	@echo "  make compile                           - Compile into ./sim"
	@echo "  make run TEST=normal_toast_test        - Run one test, with its own log/vdb/HTML report"
	@echo "  make run TEST=base_test TEST_ID=TC_01  - Run one test with +TEST_ID"
	@echo "  make run TEST=... SEED=<n>             - Run with a fixed seed (default: automatic)"
	@echo "  make sanity | corner | error           - Run a suite + merged coverage report"
	@echo "  make regression [NUM_RUNS=<n>]         - Run all tests <n> times + merged coverage report"
	@echo "  make regression PER_RUN_REPORT=1       - Also generate an HTML report per run"
	@echo "  make cov                               - Re-merge coverage of runs"
	@echo "  make clean_regression                  - Remove regression results only"
	@echo "  make clean                             - Clean all generated files in ./sim"
	@echo ""
	@echo "Reports: sim/single_runs/<TEST>/report/dashboard.html"
	@echo "         sim/regression_cm/merged/report/dashboard.html"