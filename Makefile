PYTHON ?= python3
ZIG ?= zig
ANSIBLE_PLAYBOOK ?= ansible-playbook
INVENTORY ?= ansible/inventory.yml
ANSIBLE_ARGS ?=
ZIG_TARGET ?= x86_64-windows-gnu
CXXFLAGS ?= -O2 -s

CPP_SOURCES := $(wildcard cpp/*.cpp)
CPP_BINARIES := $(patsubst cpp/%.cpp,Cache/%.exe,$(CPP_SOURCES))

.PHONY: all prepare downloads verify update check-updates deploy test clean

all: prepare

# prepare.py keeps one state record per manifest, so unchanged artifacts are skipped.
prepare: downloads $(CPP_BINARIES)

downloads: | Cache
	$(PYTHON) tools/prepare.py

Cache/%.exe: cpp/%.cpp Makefile | Cache
	$(ZIG) c++ -target $(ZIG_TARGET) $(CXXFLAGS) $< -o $@

Cache:
	mkdir -p $@

verify:
	$(PYTHON) tools/prepare.py --verify-only

update:
	$(PYTHON) tools/update_manifests.py

check-updates:
	$(PYTHON) tools/update_manifests.py --check

deploy: prepare
	@test -f "$(INVENTORY)" || (echo "Missing $(INVENTORY); copy ansible/inventory.example.yml first" >&2; exit 2)
	$(ANSIBLE_PLAYBOOK) -i "$(INVENTORY)" ansible/deploy.yml $(ANSIBLE_ARGS)

test:
	$(PYTHON) -m unittest discover -s tests -v
	$(PYTHON) -m compileall -q tools tests

clean:
	rm -rf Cache/.state
	rm -f $(CPP_BINARIES)

