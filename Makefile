.DEFAULT_GOAL := help

PYTHON ?= python
UV ?= uv
CONDA ?= conda

# Resolve the same interpreter used by doctor; never let uv rediscover a
# Windows Store execution alias from the PATH. Forward slashes work on Windows.
PYTHON_EXE = $(shell $(PYTHON) -c "import sys; print(sys.executable.replace(chr(92), '/'))")
UV_PYTHON_ARGS = --python "$(PYTHON_EXE)" --no-python-downloads

.PHONY: help doctor env-create requirements sync sync-build sync-full lock lock-check lint test check run

help:
	@echo "make doctor       Check active wifit3 Conda environment, Python, Git and uv"
	@echo "make env-create   Create the environment only if it does not exist"
	@echo "make requirements  Export runtime and dev requirements from uv.lock"
	@echo "make sync         Install runtime and core test/lint dependencies into Conda"
	@echo "make sync-build   Install runtime and packaging dependencies into Conda"
	@echo "make sync-full    Install all upstream development tools (including PyShark)"
	@echo "make lock         Resolve lock explicitly using active Conda Python"
	@echo "make lock-check   Validate the existing uv.lock without updating it"
	@echo "make lint         Ruff lint only (never format upstream code)"
	@echo "make test         Run upstream default tests (mocked USB, no chip suite)"
	@echo "make check        Validate lock, lint and tests"
	@echo "make run          Start the application explicitly"

doctor:
	@$(PYTHON) -c "import os,sys; p=os.environ.get('CONDA_PREFIX'); name=os.environ.get('CONDA_DEFAULT_ENV',''); norm=lambda s: os.path.normcase(os.path.realpath(s)); sys.exit('Activate the dedicated wifit3 Conda environment first') if not p or norm(p)!=norm(sys.prefix) or (name!='wifit3' and os.path.basename(os.path.normpath(p))!='wifit3') else None; sys.exit('Python >= 3.11 required') if sys.version_info < (3,11) else None; print('Python:',sys.version.split()[0]); print('Interpreter:',sys.executable); print('Conda:',p)"
	@$(UV) --version
	@git --version

env-create:
	$(CONDA) env create -f environment.yml

lock: doctor
	$(UV) lock $(UV_PYTHON_ARGS)

lock-check: doctor
	$(UV) lock --check $(UV_PYTHON_ARGS)

requirements: lock-check
	$(UV) export $(UV_PYTHON_ARGS) --locked --no-header --quiet --no-default-groups --no-emit-project --format requirements.txt --output-file requirements.txt
	$(UV) export $(UV_PYTHON_ARGS) --locked --no-header --quiet --no-default-groups --group dev --no-emit-project --format requirements.txt --output-file requirements-dev.txt

	$(UV) export $(UV_PYTHON_ARGS) --locked --no-header --quiet --no-default-groups --group check --no-emit-project --format requirements.txt --output-file requirements-check.txt
	$(UV) export $(UV_PYTHON_ARGS) --locked --no-header --quiet --no-default-groups --group check --group build --no-emit-project --format requirements.txt --output-file requirements-build.txt

sync: doctor requirements
	$(UV) pip install $(UV_PYTHON_ARGS) --require-hashes -r requirements-check.txt
	$(UV) pip install $(UV_PYTHON_ARGS) --no-deps -e .
	$(UV) pip check $(UV_PYTHON_ARGS)

sync-build: doctor requirements
	$(UV) pip install $(UV_PYTHON_ARGS) --require-hashes -r requirements-build.txt
	$(UV) pip install $(UV_PYTHON_ARGS) --no-deps -e .
	$(UV) pip check $(UV_PYTHON_ARGS)

sync-full: doctor requirements
	$(UV) pip install $(UV_PYTHON_ARGS) --require-hashes -r requirements-dev.txt
	$(UV) pip install $(UV_PYTHON_ARGS) --no-deps -e .
	$(UV) pip check $(UV_PYTHON_ARGS)

lint: doctor
	"$(PYTHON_EXE)" -m ruff check src/

test: doctor
	"$(PYTHON_EXE)" -m pytest

check: lock-check lint test

run: doctor
	"$(PYTHON_EXE)" -m wifit3
