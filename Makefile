BLOOD ?= blood
FUZZ ?= 30s

.PHONY: check pure lint test example fuzz coremedia outside installed

check: pure lint test example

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
