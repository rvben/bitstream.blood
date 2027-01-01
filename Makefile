BLOOD ?= blood
FUZZ ?= 30s

.PHONY: check pure lint test example fuzz coremedia outside installed

check: export BLOOD_NO_VERDICT_CACHE := 1
check: pure lint test example

.PHONY: test-cached
test-cached: export BLOOD_DB = $(TEST_DB)
test-cached:
	@case "$$BLOOD_DB" in /*) ;; *) echo "set TEST_DB to an absolute path for this checkout" >&2; exit 2;; esac
	$(MAKE) test

pure:
	./scripts/check-pure.sh

lint:
	$(BLOOD) check .
	$(BLOOD) lint .
	cd example && $(BLOOD) check .
	cd check && $(BLOOD) check .

test:
	$(BLOOD) test . --timeout 120

fuzz:
	$(BLOOD) test . -k trap --fuzz $(FUZZ)

example:
	mkdir -p .build
	cd example && $(BLOOD) build example.main -o ../.build/example --dev
	.build/example

# Apple Core Media reads the parameter sets independently of the library.
coremedia:
	mkdir -p .build
	cd check && $(BLOOD) build samples.main -o ../.build/samples --dev
	.build/samples > .build/parameters.bin
	xcrun clang -std=c17 -fblocks -Wall -Wextra -Werror -framework CoreMedia -framework CoreFoundation check/read.c -o .build/read
	.build/read < .build/parameters.bin

outside installed:
	./scripts/consumer.sh "$@" "$(BLOOD)"

# Exercise the selected compiler even when the workspace pins a different version.
.PHONY: compat
compat: export BLOOD_TOOLCHAIN := local
compat: export BLOOD_NO_VERDICT_CACHE := 1
compat:
	$(BLOOD) --version
	$(MAKE) -j1 check
