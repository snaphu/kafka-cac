
.PHONY: coverage unit lint

all: lint unit

clean:
	@/bin/rm -Rf coverage

lint:
	@ci-lint.sh

unit:
	@bats --timing test

coverage:
	@kcov --bash-dont-parse-binary-dir --include-path=. ./coverage bats --timing test
