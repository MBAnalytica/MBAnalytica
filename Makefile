# MBAnalytica: build and check everything inside this folder.
#
#   make            check the tools, download MB.m, MBresolve.m, barnesroutines.m, MBConicHulls.wl, PolyLogTools, HPL and
#                   HypExp from their
#                   authors' pages, build HyperFLINT, create the Python environment, fetch the large HPL tables,
#                   write config.m
#   make deps       check the system packages and install the missing ones after you answer y (CONFIRM=yes: without
#                   asking)
#   make install    build everything (as make) and put this folder on Mathematica's $Path (one line in init.m);
#                   make uninstall removes that line
#   make test       run the installation test (a few minutes): the package loaded by name, two examples with every method,
#                   and the full output in a log file
#   make benchmark  the MB1-MB14 benchmarks of the paper (hours)
#   make clean      remove the build, the Python environment, the downloaded packages and the downloaded tables
#
# Variables:  RISC=/folder/with/HarmonicSums-Sigma-EvaluateMultiSums
#             TABLES=/folder/with/the/HPL/tables (optional: otherwise they are downloaded from TABLES_URL)
#             UPSTREAM=/folder with HPL-2.0.tar.gz, HypExp-2.0.tar.gz, MB/{MB.m,MBresolve.m,barnesroutines.m,README.md}
#               MBConicHulls/ (the files of MBCH_FILES) and PolyLogTools/ (the files of PLT_FILES)
#               (optional, for machines without internet access: otherwise they are downloaded)
#             WOLFRAMSCRIPT=/path/to/wolframscript   GINSH=/path/to/ginsh   CMAKE=/path/to/cmake   JOBS=8

SHELL := /bin/bash
ROOT := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
# the folder of HarmonicSums, Sigma and EvaluateMultiSums: RISC=/path, otherwise the one an earlier make wrote into config.m
RISC ?= $(shell sed -n 's/^  "RISCPath" -> "\(.*\)",$$/\1/p' "$(ROOT)/config.m" 2>/dev/null)
OS := $(shell uname -s)
JOBS ?= 4

HF_SRC := $(ROOT)/dep/IntVolFLINT/src
HF_BIN := $(ROOT)/dep/IntVolFLINT/bin
HF_VERSION := 1.2.13
HPL := $(ROOT)/dep/HPL
TABLE_FILES := h9table.mat h10table.mat ms9_rules.mx mspm9_rules.mx ms10_rules_v2.mx mspm10_rules.mx
# the weight-9 and weight-10 HPL tables, gzipped, as assets of the GitHub release hpl-tables-v1
TABLES_URL ?= https://github.com/MBAnalytica/MBAnalytica/releases/download/hpl-tables-v1

# third-party packages that are not redistributed with MBAnalytica: make downloads them from their authors' pages,
# checks them against dep/UPSTREAM.sha256, unpacks the files below, applies dep/HPL/HPL.m.patch and
# dep/PolyLogTools.patch and checks the
# result against dep/UPSTREAM_FILES.sha256
DL := $(ROOT)/dep/.downloads
HPL_URL ?= https://www.physik.uzh.ch/data/HPL/HPL-2.0.tar.gz
HYPEXP_URL ?= https://www.physik.uzh.ch/data/HypExp/HypExp-2.0.tar.gz
MB_COMMIT := 5ddd820144c1e50c3e1d35f21ad6f0d167dbff20
MB_URL ?= https://gitlab.com/feynmanintegrals/MB/-/raw/$(MB_COMMIT)
HPL_FILES := HPL.m HPL_README HPLnolicense nmzv.m h6table.mat HPLatI1.m HPLatI2.m HPLatI3.m HPLatI4.m HPLatI5.m HPLatI6.m \
  numHPLatI4.m numHPLatI5.m numHPLatI6.m MinimalSet2.m MinimalSet3.m MinimalSet4.m MinimalSet5.m MinimalSet6.m \
  MinimalSetpm2.m MinimalSetpm3.m MinimalSetpm4.m MinimalSetpm5.m MinimalSetpm6.m
HYPEXP_FILES := HypExp.m README collectedfunctions.out listintegralsminimal.m rrarg.m rrlpnHPL_private.out2 rulesalgorithm.m \
  PZRule2.m PZRule3.m PZRule4.m PZRule5.m PZRule6.m PZRule7.m PZRule8.m PZRule9.m PZRule10.m
MB_FILES := MB.m MBresolve.m barnesroutines.m README.md
MBCH_COMMIT := 7d75915ba3c2e5f92f89b1cfa2ee4db5fcf1cee8
MBCH_URL ?= https://raw.githubusercontent.com/SumitBanikGit/MBConicHulls/$(MBCH_COMMIT)
MBCH_FILES := LICENSE MBConicHulls.wl MultivariateResidues.m README.md
PLT_COMMIT := e0284d0cba0299f6d584094a053d3e890d13aebe
PLT_URL ?= https://gitlab.com/pltteam/plt/-/raw/$(PLT_COMMIT)
PLT_FILES := PolyLogTools.m README.md Usage.m core/CanonicalIntegrator.m core/Coproduct.m core/DenominatorReduction.m \
  core/FitReduction.m core/GiNaCInterface.m core/Gint.m core/IntegrationSymbols.m core/LyndonWords.m core/PSLQ.m \
  core/PeriodMatrix.m core/PolyLogToolBox.m core/Reduction.m core/Regularization.m core/ShuffleAlgebra.m \
  core/Symbols.m core/sixrootunity.m lib/Coproduct12.m lib/Coproduct8.m lib/G12.m lib/G13.m lib/Gm12.m lib/Gm13.m \
  lib/HPLBasis2.m lib/HPLBasis3.m lib/HPLBasis4.m lib/HPLBasis5.m lib/LyndonDecompositionRules2.m \
  lib/LyndonDecompositionRules3.m lib/LyndonDecompositionRules4.m lib/LyndonDecompositionRules5.m \
  lib/LyndonDecompositionRules6.m lib/LyndonWords2.m lib/LyndonWords3.m lib/LyndonWords4.m lib/LyndonWords5.m \
  lib/LyndonWords6.m lib/MZV7.m lib/MZV8.m lib/SpecialPolyLogIdentities.m lib/Weight5.m lib/Weight6.m lib/cLL.m \
  lib/cLi.m

WOLFRAMSCRIPT ?= $(firstword $(shell command -v wolframscript 2>/dev/null) \
  $(wildcard /Applications/Wolfram.app/Contents/MacOS/wolframscript) \
  $(wildcard /Applications/Mathematica.app/Contents/MacOS/wolframscript))
GINSH ?= $(shell command -v ginsh 2>/dev/null)
PYTHON3 ?= $(shell command -v python3 2>/dev/null)

ifeq ($(OS),Darwin)
  BREW := $(shell command -v brew 2>/dev/null)
  BREW_PREFIX := $(if $(BREW),$(shell brew --prefix 2>/dev/null),/opt/homebrew)
  # a conda environment or a private prefix early on PATH (Anaconda's gmp and libc++, an old FLINT in ~/.local) breaks
  # the link of HyperFLINT on macOS (the binary is killed at start): FLINT and HyperFLINT are configured and built with
  # the tools and libraries of Homebrew only
  BUILD_ENV := env -u CONDA_PREFIX PATH=$(BREW_PREFIX)/bin:/usr/bin:/bin:/usr/sbin:/sbin \
    PKG_CONFIG_PATH=$(ROOT)/dep/IntVolFLINT/flint/lib/pkgconfig:$(BREW_PREFIX)/lib/pkgconfig
  OMP_ROOT := $(if $(BREW),$(shell brew --prefix libomp 2>/dev/null),)
  CMAKE_PLATFORM := -DCMAKE_CXX_COMPILER=/usr/bin/clang++ $(if $(OMP_ROOT),-DOpenMP_ROOT=$(OMP_ROOT),)
  # mimalloc, an optional allocator of HyperFLINT, is linked only when Homebrew has installed version 3.3 or later, the
  # oldest one the build accepts; brew --prefix mimalloc names a prefix also when the formula is absent, which turned the
  # allocator on and made cmake fail (review of 872a50e), so the installed versions are read instead
  MIMALLOC_VERSIONS := $(if $(BREW),$(shell brew list --versions mimalloc 2>/dev/null),)
  MIMALLOC := $(if $(shell echo '$(MIMALLOC_VERSIONS)' | awk '{for (i = 2; i <= NF; i++) {split($$i, v, "."); \
    if (v[1] + 0 > 3 || (v[1] + 0 == 3 && v[2] + 0 >= 3)) {print "yes"; exit}}}'),ON,OFF)
  DEPS_COMMAND := brew install cmake flint gmp mpfr libomp mimalloc ginac python
else ifneq ($(shell command -v dnf 2>/dev/null),)
  BUILD_ENV :=
  CMAKE_PLATFORM :=
  MIMALLOC := OFF
  DEPS_COMMAND := sudo dnf install -y cmake gcc-c++ pkgconf-pkg-config patch gmp-devel mpfr-devel flint-devel ginac-utils python3
else
  BUILD_ENV :=
  CMAKE_PLATFORM :=
  MIMALLOC := OFF
  DEPS_COMMAND := sudo apt install -y cmake g++ pkg-config patch libflint-dev libgmp-dev libmpfr-dev ginac-tools python3-venv
endif

# cmake is the first one that runs, so that a broken cmake early on PATH no longer hides a working one (a pip wrapper
# whose Python package was removed, /usr/local/bin/cmake, made make deps report cmake missing while apt had installed
# /usr/bin/cmake).  On macOS only Homebrew (both of its prefixes: a shell whose PATH starts with /usr/local finds an Intel
# brew next to the one of /opt/homebrew), the system folders and CMake.app are searched, because the build runs with the
# tools of Homebrew only.  CMAKE=/path/to/cmake skips the search
ifeq ($(OS),Darwin)
  CMAKE_SEARCH := $(BREW_PREFIX)/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:/Applications/CMake.app/Contents/bin
else
  CMAKE_SEARCH := $(PATH):/usr/bin:/bin:/usr/local/bin:/snap/bin
endif
ifeq ($(origin CMAKE),undefined)
  CMAKE := $(shell search='$(CMAKE_SEARCH)'; IFS=:; for d in $$search; do \
    if [ -x "$$d/cmake" ] && "$$d/cmake" --version >/dev/null 2>&1; then echo "$$d/cmake"; exit 0; fi; done; echo cmake)
endif

# the SHA-256 check of the HPL tables: shasum (macOS, Debian) or sha256sum (coreutils: RHEL, Fedora)
SHA256 := $(if $(shell command -v shasum 2>/dev/null),shasum -a 256,sha256sum)

# downloads are retried five times; a connection reset by the server is retried only with --retry-all-errors (curl
# 7.71 and later), with an older curl only timeouts and the HTTP codes 408, 429 and 5xx are
CURL_RETRY := --retry 5 --retry-delay 3 $(shell curl --retry-all-errors --version >/dev/null 2>&1 && echo --retry-all-errors)

# HyperFLINT needs FLINT >= 3.4; an older system FLINT (Ubuntu 24.04 ships 3.0) is replaced by a private build of
# FLINT $(FLINT_LOCAL_VERSION) inside the package folder
FLINT_MIN := 3.4
FLINT_LOCAL_VERSION := 3.6.0
FLINT_PREFIX := $(ROOT)/dep/IntVolFLINT/flint
SYSTEM_FLINT_OK := $(shell $(BUILD_ENV) pkg-config --atleast-version=$(FLINT_MIN) flint 2>/dev/null && echo yes)
ifeq ($(SYSTEM_FLINT_OK),yes)
  FLINT_DEP :=
else
  FLINT_DEP := $(FLINT_PREFIX)/lib/pkgconfig/flint.pc
  export PKG_CONFIG_PATH := $(FLINT_PREFIX)/lib/pkgconfig:$(PKG_CONFIG_PATH)
endif

CMAKE_FLAGS := -DCMAKE_BUILD_TYPE=Release -DHF_VERSION=$(HF_VERSION) -DHF_LIBRARYLINK=OFF -DHF_OPENMP=ON \
  -DHF_MIMALLOC=$(MIMALLOC) $(CMAKE_PLATFORM)

.PHONY: all check deps upstream hyperflint python tables config test regression install uninstall benchmark clean

all: check upstream hyperflint python tables config
	@echo ""
	@echo "MBAnalytica is built.$(if $(filter install,$(MAKECMDGOALS)),, Run  make install  to put it on the \$$Path of Mathematica, then  make test .)"

# ---- tools -------------------------------------------------------------------------------------------------------

check:
	@missing=0; \
	if $(BUILD_ENV) "$(CMAKE)" --version >/dev/null 2>&1; then \
	  echo "  found    cmake $$($(BUILD_ENV) "$(CMAKE)" --version | head -1 | awk '{print $$3}') ($(CMAKE))"; \
	else echo "  MISSING  cmake (or it does not run; set CMAKE=/path/to/cmake)"; missing=1; fi; \
	( search='$(CMAKE_SEARCH)'; IFS=:; seen=":"; for d in $$search; do c="$$d/cmake"; \
	    case "$$seen" in *":$$c:"*) continue ;; esac; seen="$$seen$$c:"; \
	    if [ "$$c" != "$(CMAKE)" ] && [ -x "$$c" ] && ! "$$c" --version >/dev/null 2>&1; then \
	      echo "  note     $$c does not run and is skipped"; fi; done ); \
	if command -v pkg-config >/dev/null 2>&1; then echo "  found    pkg-config"; else echo "  MISSING  pkg-config"; missing=1; fi; \
	if command -v patch >/dev/null 2>&1; then echo "  found    patch"; else echo "  MISSING  patch (HPL.m and PolyLogTools are patched after the download)"; missing=1; fi; \
	for lib in gmp mpfr; do \
	  if pkg-config --exists $$lib 2>/dev/null || [ -n "$$(ls /usr/include/$$lib.h /opt/homebrew/include/$$lib.h /usr/local/include/$$lib.h 2>/dev/null)" ]; \
	  then echo "  found    $$lib"; else echo "  MISSING  $$lib (development files)"; missing=1; fi; \
	done; \
	if [ "$(SYSTEM_FLINT_OK)" = "yes" ]; then echo "  found    flint $$($(BUILD_ENV) pkg-config --modversion flint)"; \
	elif [ -f "$(FLINT_PREFIX)/lib/pkgconfig/flint.pc" ]; then echo "  found    flint $(FLINT_LOCAL_VERSION) (private build in dep/IntVolFLINT/flint; the system FLINT is older than $(FLINT_MIN))"; \
	else echo "  note     the system FLINT is absent or older than $(FLINT_MIN): make builds FLINT $(FLINT_LOCAL_VERSION) in dep/IntVolFLINT/flint"; fi; \
	if [ -n "$(GINSH)" ]; then echo "  found    ginsh ($(GINSH))"; else echo "  MISSING  ginsh (GiNaC)"; missing=1; fi; \
	if [ "$(OS)" = Darwin ]; then if [ "$(MIMALLOC)" = ON ]; then echo "  found    mimalloc $(wordlist 2,99,$(MIMALLOC_VERSIONS))"; \
	  else echo "  note     mimalloc 3.3 or later is not installed: HyperFLINT is built without this optional allocator"; fi; fi; \
	if [ -n "$(PYTHON3)" ]; then echo "  found    python3 ($(PYTHON3))"; else echo "  MISSING  python3"; missing=1; fi; \
	if [ -n "$(WOLFRAMSCRIPT)" ]; then echo "  found    wolframscript ($(WOLFRAMSCRIPT))"; \
	else echo "  MISSING  wolframscript (it comes with Mathematica; set WOLFRAMSCRIPT=/path if it is not on PATH)"; missing=1; fi; \
	if [ $$missing = 1 ]; then \
	  if [ "$(FROM_DEPS)" != yes ]; then echo ""; echo "Install the missing system packages with:"; echo "  $(DEPS_COMMAND)"; \
	  echo "(or run  make deps , which runs that command after you answer y)"; fi; exit 1; fi

# the system packages are checked first; only when one is missing is the command shown and, after a y, run
deps:
	@if $(MAKE) --no-print-directory check FROM_DEPS=yes; then echo ""; echo "All the system packages MBAnalytica needs are present."; exit 0; fi; \
	echo ""; echo "The missing system packages are installed with:"; echo "  $(DEPS_COMMAND)"; \
	install_deps() { $(DEPS_COMMAND) || return 1; echo ""; $(MAKE) --no-print-directory check FROM_DEPS=yes && return 0; \
	  echo ""; echo "The packages are installed, but the check still fails: a tool that is installed does not run or is not found."; \
	  echo "Give its path to make, for example  make deps CMAKE=/path/to/cmake  (also GINSH, PYTHON3 and WOLFRAMSCRIPT)."; return 1; }; \
	if [ "$(CONFIRM)" = "yes" ]; then install_deps; exit $$?; \
	elif [ -t 0 ]; then \
	  while read -r -p "Run this command now? [y/n] " answer; do \
	    case "$$answer" in \
	      [yY]|[yY][eE][sS]) install_deps; exit $$? ;; \
	      [nN]|[nN][oO]) echo "Not run."; exit 0 ;; \
	      *) echo "Please answer y (yes) or n (no)." ;; \
	    esac; \
	  done; echo ""; echo "Not run."; \
	else echo "Run  make deps  in a terminal to be asked, or  make deps CONFIRM=yes  to run it without asking."; fi

# ---- MB.m, MBresolve.m, barnesroutines.m, MBConicHulls.wl, PolyLogTools, HPL 2.0 and HypExp 2.0 (downloaded) -------

upstream:
	@if cd "$(ROOT)/dep" && $(SHA256) -c UPSTREAM_FILES.sha256 > /dev/null 2>&1; then \
	  echo "  MB.m, MBresolve.m, barnesroutines.m, MBConicHulls.wl, PolyLogTools, HPL 2.0 and HypExp 2.0 present and verified"; exit 0; fi; \
	mkdir -p "$(DL)/MB" "$(DL)/MBConicHulls" "$(DL)/PolyLogTools/core" "$(DL)/PolyLogTools/lib" "$(HPL)" "$(ROOT)/dep/HypExp" \
	  "$(ROOT)/dep/MB" "$(ROOT)/dep/MBConicHulls" \
	  "$(ROOT)/dep/PolyLogTools/core" "$(ROOT)/dep/PolyLogTools/lib"; \
	verified() { want=$$(awk -v f="$$1" '$$2 == f {print $$1}' "$(ROOT)/dep/UPSTREAM.sha256"); \
	  [ -n "$$want" ] && [ -f "$(DL)/$$1" ] && [ "$$($(SHA256) "$(DL)/$$1" | cut -d' ' -f1)" = "$$want" ]; }; \
	fetch() { if verified "$$1"; then return 0; fi; \
	  if [ -n "$(UPSTREAM)" ] && [ -f "$(UPSTREAM)/$$1" ]; then cp "$(UPSTREAM)/$$1" "$(DL)/$$1"; \
	  else echo "  downloading $$2"; curl -fsSL $(CURL_RETRY) -o "$(DL)/$$1" "$$2"; fi; }; \
	fetch HPL-2.0.tar.gz "$(HPL_URL)" && fetch HypExp-2.0.tar.gz "$(HYPEXP_URL)" || exit 1; \
	for f in $(MB_FILES); do fetch "MB/$$f" "$(MB_URL)/$$f" || exit 1; done; \
	for f in $(MBCH_FILES); do fetch "MBConicHulls/$$f" "$(MBCH_URL)/$$f" || exit 1; done; \
	for f in $(PLT_FILES); do fetch "PolyLogTools/$$f" "$(PLT_URL)/$$f" || exit 1; done; \
	cd "$(DL)" && $(SHA256) -c "$(ROOT)/dep/UPSTREAM.sha256" > /dev/null || \
	  { echo "A download does not match dep/UPSTREAM.sha256; give local copies with UPSTREAM=/path"; exit 1; }; \
	rm -rf "$(DL)/x" && mkdir -p "$(DL)/x" && tar xzf HPL-2.0.tar.gz -C x && tar xzf HypExp-2.0.tar.gz -C x || exit 1; \
	for f in $(HPL_FILES); do cp "$(DL)/x/HPL-2.0/$$f" "$(HPL)/$$f" || exit 1; done; \
	for f in $(HYPEXP_FILES); do cp "$(DL)/x/HypExp-2.0/$$f" "$(ROOT)/dep/HypExp/$$f" || exit 1; done; \
	for f in $(MB_FILES); do cp "$(DL)/MB/$$f" "$(ROOT)/dep/MB/$$f" || exit 1; done; \
	for f in $(MBCH_FILES); do cp "$(DL)/MBConicHulls/$$f" "$(ROOT)/dep/MBConicHulls/$$f" || exit 1; done; \
	for f in $(PLT_FILES); do cp "$(DL)/PolyLogTools/$$f" "$(ROOT)/dep/PolyLogTools/$$f" || exit 1; done; \
	patch -s "$(HPL)/HPL.m" < "$(HPL)/HPL.m.patch" || exit 1; \
	patch -s -p1 -d "$(ROOT)/dep/PolyLogTools" < "$(ROOT)/dep/PolyLogTools.patch" || exit 1; \
	rm -rf "$(DL)/x"; \
	cd "$(ROOT)/dep" && $(SHA256) -c UPSTREAM_FILES.sha256 > /dev/null || \
	  { echo "The installed third-party files do not match dep/UPSTREAM_FILES.sha256"; exit 1; }; \
	echo "  MB.m, MBresolve.m, barnesroutines.m, MBConicHulls.wl, PolyLogTools, HPL 2.0 and HypExp 2.0 downloaded and verified (HPL.m and PolyLogTools patched)"

# ---- HyperFLINT ---------------------------------------------------------------------------------------------------

# the binaries depend on every source, header and CMake file of the fork (outside its build folders), so that a changed
# source rebuilds them (audit of 2026-11-09: newer sources left "make hyperflint" with nothing to do)
HF_SOURCES := $(shell find "$(HF_SRC)" -path "$(HF_SRC)/build*" -prune -o -type f \( -name "*.cpp" -o -name "*.hpp" \
  -o -name "*.h" -o -name "*.c" -o -name "*.cc" -o -name "*.inc" -o -name "CMakeLists.txt" -o -name "*.cmake" \
  -o -name "CMakePresets.json" -o -name "*.map" -o -name "exports.txt" \) -print 2>/dev/null)

hyperflint: $(HF_BIN)/hyperflint $(HF_BIN)/hyperflint_guarded

$(FLINT_PREFIX)/lib/pkgconfig/flint.pc:
	@echo "Building FLINT $(FLINT_LOCAL_VERSION) in $(FLINT_PREFIX) (the system FLINT is older than $(FLINT_MIN)) ..."
	mkdir -p "$(FLINT_PREFIX)/src"
	curl -fsSL $(CURL_RETRY) -o "$(FLINT_PREFIX)/src/flint.tar.gz" \
	  "https://github.com/flintlib/flint/releases/download/v$(FLINT_LOCAL_VERSION)/flint-$(FLINT_LOCAL_VERSION).tar.gz"
	tar xzf "$(FLINT_PREFIX)/src/flint.tar.gz" -C "$(FLINT_PREFIX)/src"
	cd "$(FLINT_PREFIX)/src/flint-$(FLINT_LOCAL_VERSION)" && $(BUILD_ENV) ./configure --prefix="$(FLINT_PREFIX)" > "$(FLINT_PREFIX)/build.log" 2>&1 && \
	  $(BUILD_ENV) $(MAKE) -j $(JOBS) >> "$(FLINT_PREFIX)/build.log" 2>&1 && $(BUILD_ENV) $(MAKE) install >> "$(FLINT_PREFIX)/build.log" 2>&1 || \
	  { tail -20 "$(FLINT_PREFIX)/build.log"; exit 1; }
	rm -rf "$(FLINT_PREFIX)/src"
	@echo "  FLINT $(FLINT_LOCAL_VERSION) built"

$(HF_BIN)/hyperflint: $(FLINT_DEP) $(HF_SOURCES)
	@echo "Building HyperFLINT $(HF_VERSION) (IntVolFLINT fork) ..."
	$(BUILD_ENV) "$(CMAKE)" -S "$(HF_SRC)" -B "$(HF_SRC)/build" $(CMAKE_FLAGS) -DHF_BUILD_VARIANT=mbanalytica > "$(HF_SRC)/build.log" 2>&1 || \
	  { tail -20 "$(HF_SRC)/build.log"; exit 1; }
	$(BUILD_ENV) "$(CMAKE)" --build "$(HF_SRC)/build" --target hyperflint-cli -j $(JOBS) >> "$(HF_SRC)/build.log" 2>&1 || \
	  { tail -20 "$(HF_SRC)/build.log"; exit 1; }
	mkdir -p "$(HF_BIN)"
	cp "$(HF_SRC)/build/hyperflint" "$(HF_BIN)/hyperflint"
	@"$(HF_BIN)/hyperflint" --version 2>/dev/null | grep -q "HF_VERSION" && echo "  HyperFLINT built: $(HF_BIN)/hyperflint"

# the refusal of factors that are not linear in the integration variable, once the separate guarded build, is part of
# every build (src/integrator/transform.cpp); hyperflint_guarded is the same binary, under the name that the parameter
# Subtraction ladder and config.m use
$(HF_BIN)/hyperflint_guarded: $(HF_BIN)/hyperflint
	cp "$(HF_BIN)/hyperflint" "$(HF_BIN)/hyperflint_guarded"
	@echo "  guarded HyperFLINT: $(HF_BIN)/hyperflint_guarded (the same build)"

# ---- Python environment of the u-dependent Subtraction route -----------------------------------------------------

# only the Subtraction method with kinematic variables needs it; a Python that already has numpy, scipy and sympy
# (PYTHON=/path, or python3 itself) is used as it is, otherwise make creates .venv; a failure here is only a warning
PYTHON ?=
PY_PACKAGES := import numpy, scipy, sympy

python:
	@if [ -n "$(PYTHON)" ] && "$(PYTHON)" -c "$(PY_PACKAGES)" 2>/dev/null; then \
	  echo "$(PYTHON)" > "$(ROOT)/.python"; echo "  Python: $(PYTHON) (numpy, scipy, sympy present)"; \
	elif [ -x "$(ROOT)/.venv/bin/python3" ] && "$(ROOT)/.venv/bin/python3" -c "$(PY_PACKAGES)" 2>/dev/null; then \
	  echo "$(ROOT)/.venv/bin/python3" > "$(ROOT)/.python"; echo "  Python environment present: $(ROOT)/.venv"; \
	elif "$(PYTHON3)" -m venv "$(ROOT)/.venv" >/dev/null 2>&1 && \
	     "$(ROOT)/.venv/bin/pip" install --quiet -r "$(ROOT)/src/SymbolicInt/parameter_support/requirements.txt"; then \
	  echo "$(ROOT)/.venv/bin/python3" > "$(ROOT)/.python"; echo "  Python environment ready: $(ROOT)/.venv"; \
	elif [ -n "$(PYTHON3)" ] && "$(PYTHON3)" -c "$(PY_PACKAGES)" 2>/dev/null; then \
	  rm -rf "$(ROOT)/.venv"; echo "$(PYTHON3)" > "$(ROOT)/.python"; \
	  echo "  Python: $(PYTHON3) (numpy, scipy, sympy present; no .venv needed)"; \
	else \
	  rm -rf "$(ROOT)/.venv"; echo "" > "$(ROOT)/.python"; \
	  echo "  WARNING: no Python with numpy, scipy and sympy, and .venv could not be created."; \
	  echo "  Only the Subtraction method with kinematic variables needs it. Install python3-venv, or give PYTHON=/path."; \
	fi

# ---- the weight-9 and weight-10 HPL tables (too large for git) ---------------------------------------------------

tables:
	@for f in $(TABLE_FILES); do \
	  if [ -f "$(HPL)/$$f" ]; then continue; fi; \
	  if [ -n "$(TABLES)" ] && [ -f "$(TABLES)/$$f" ]; then cp "$(TABLES)/$$f" "$(HPL)/$$f"; \
	  elif [ -n "$(TABLES)" ] && [ -f "$(TABLES)/$$f.gz" ]; then gunzip -c "$(TABLES)/$$f.gz" > "$(HPL)/$$f" || exit 1; \
	  elif [ -n "$(TABLES_URL)" ]; then echo "  downloading $$f.gz"; \
	    curl -fL $(CURL_RETRY) -o "$(HPL)/$$f.gz" "$(TABLES_URL)/$$f.gz" && gunzip -f "$(HPL)/$$f.gz" || exit 1; \
	  else echo "The HPL table $$f is missing. Give the folder that holds it: make TABLES=/path"; exit 1; fi; \
	done
	@cd "$(HPL)" && $(SHA256) -c "$(ROOT)/dep/HPL_TABLES.sha256" > /dev/null && echo "  HPL weight 9 and 10 tables present and verified"

# ---- config.m: the paths found on this machine, read by MBAnalytica.wl and by every worker ------------------------

# config.m reads .python, so it is written after the python target (with make -j it read .python before python had
# written it and recorded "Python" -> ""; audit of 2026-11-09), through a temporary file and a rename
config: python
	@{ echo "(* written by make on $$(date '+%Y-%m-%d %H:%M'); run make config to refresh it *)"; \
	   echo "<|"; \
	   echo "  \"Ginsh\" -> \"$(GINSH)\","; \
	   echo "  \"HyperFLINT\" -> \"$(HF_BIN)/hyperflint\","; \
	   echo "  \"HyperFLINTGuarded\" -> \"$(HF_BIN)/hyperflint_guarded\","; \
	   echo "  \"Python\" -> \"$$(cat "$(ROOT)/.python" 2>/dev/null)\","; \
	   echo "  \"RISCPath\" -> \"$(RISC)\","; \
	   echo "  \"WolframScript\" -> \"$(WOLFRAMSCRIPT)\""; \
	   echo "|>"; } > "$(ROOT)/config.m.tmp.$$$$" && mv -f "$(ROOT)/config.m.tmp.$$$$" "$(ROOT)/config.m"
	@echo "  config.m written"

# ---- tests -------------------------------------------------------------------------------------------------------

# the lines of the test (stderr) go to the terminal, and the output of the methods and of their dependencies (stdout)
# to a log file, whose name is printed at the end
test:
	@if [ -z "$(WOLFRAMSCRIPT)" ]; then echo "wolframscript not found; set WOLFRAMSCRIPT=/path/to/wolframscript"; exit 1; fi
	@tmp="$${TMPDIR:-/tmp}"; log="$${tmp%/}/mbanalytica_install_test.log"; \
	"$(WOLFRAMSCRIPT)" -file "$(ROOT)/tests/InstallTest.wls" 2>&1 > "$$log"; status=$$?; \
	echo "(the full output of the test is in $$log)"; exit $$status

# the regression tests of the defects found in the audit of 2026-11-09 (exact results or controlled refusals), and the
# tests of the native job caches; a nonzero exit code when any test fails
regression:
	@if [ -z "$(WOLFRAMSCRIPT)" ]; then echo "wolframscript not found; set WOLFRAMSCRIPT=/path/to/wolframscript"; exit 1; fi
	"$(WOLFRAMSCRIPT)" -file "$(ROOT)/tests/RegressionTest.wls"
	@PY=$$(cat "$(ROOT)/.python" 2>/dev/null); if [ -z "$$PY" ] || [ ! -x "$$PY" ]; then PY=python3; fi; \
	"$$PY" -I "$(ROOT)/tests/native_cache_test.py"

benchmark:
	@if [ -z "$(WOLFRAMSCRIPT)" ]; then echo "wolframscript not found; set WOLFRAMSCRIPT=/path/to/wolframscript"; exit 1; fi
	"$(WOLFRAMSCRIPT)" -file "$(ROOT)/tests/benchmark/run_regression.wls"

# ---- $Path entry in Mathematica's init.m -------------------------------------------------------------------------

# the build (as make), then the $Path line of this folder in init.m; a line of another folder (an earlier clone) is
# replaced, and a fresh kernel checks that << MBAnalytica.wl then loads this folder (without ".", the current
# directory on $Path, which is this folder while make runs)
install: all
	@"$(WOLFRAMSCRIPT)" -code 'f = FileNameJoin[{$$UserBaseDirectory, "Kernel", "init.m"}]; \
	  line = "If[!MemberQ[$$Path, \"$(ROOT)\"], AppendTo[$$Path, \"$(ROOT)\"]] (* MBAnalytica *)"; \
	  lines = If[FileExistsQ[f], StringSplit[Import[f, "Text"], "\n"], {}]; \
	  ours = Select[lines, StringContainsQ[#, "(* MBAnalytica *)"] &]; \
	  If[ours === {line}, Print["  this folder is on the $$Path of Mathematica already (", f, ")"], \
	    Quiet[CreateDirectory[DirectoryName[f]]]; \
	    Export[f, StringRiffle[Append[Select[lines, ! MemberQ[ours, #] &], line], "\n"] <> "\n", "Text"]; \
	    Print[If[ours === {}, "  added this folder to the $$Path of Mathematica in ", "  replaced the MBAnalytica line of an earlier folder in "], f]]; Exit[0]'
	@found=$$("$(WOLFRAMSCRIPT)" -code 'f = Block[{$$Path = DeleteCases[$$Path, "."]}, FindFile["MBAnalytica.wl"]]; If[StringQ[f], ExpandFileName[f], "nothing"]' 2>/dev/null | tail -1); \
	if [ "$$found" = "$(ROOT)/MBAnalytica.wl" ]; then echo "  << MBAnalytica.wl loads $$found"; echo ""; \
	  echo "MBAnalytica is installed. Run  make test  to check it."; \
	else echo "  << MBAnalytica.wl loads $$found instead of $(ROOT)/MBAnalytica.wl: another copy comes earlier on the \$$Path of Mathematica"; exit 1; fi

uninstall:
	@"$(WOLFRAMSCRIPT)" -code 'f = FileNameJoin[{$$UserBaseDirectory, "Kernel", "init.m"}]; \
	  If[FileExistsQ[f], lines = StringSplit[Import[f, "Text"], "\n"]; \
	    Export[f, StringRiffle[Select[lines, ! StringContainsQ[#, "(* MBAnalytica *)"] &], "\n"] <> "\n", "Text"]]; \
	  Print["removed the MBAnalytica line from ", f]; Exit[0]'

clean:
	rm -rf "$(HF_SRC)/build" "$(HF_SRC)/build-guarded" "$(HF_SRC)/build-guarded-src" "$(HF_SRC)"/build*.log "$(FLINT_PREFIX)" \
	  "$(HF_BIN)" "$(ROOT)/.venv" "$(ROOT)/.python" "$(ROOT)/config.m"
	cd "$(HPL)" && rm -f $(TABLE_FILES) $(HPL_FILES)
	cd "$(ROOT)/dep/HypExp" && rm -f $(HYPEXP_FILES)
	cd "$(ROOT)/dep/MB" && rm -f $(MB_FILES)
	cd "$(ROOT)/dep/PolyLogTools" && rm -f $(PLT_FILES)
	cd "$(ROOT)/dep/MBConicHulls" && rm -f $(MBCH_FILES)
	rm -rf "$(DL)"
