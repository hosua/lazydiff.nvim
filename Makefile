.PHONY: test integration smoke fmt check

# plenary busted, one headless nvim per spec file.
test:
	nvim --headless -u tests/minimal_init.lua \
	  -c "PlenaryBustedDirectory tests/spec { minimal_init = 'tests/minimal_init.lua', sequential = true }"

# Runs against a throwaway XDG tree so a bug can never touch real user data.
integration:
	@tmp=$$(mktemp -d) && \
	  XDG_DATA_HOME=$$tmp/data XDG_STATE_HOME=$$tmp/state XDG_CACHE_HOME=$$tmp/cache XDG_CONFIG_HOME=$$tmp/config \
	  nvim --headless -u tests/minimal_init.lua \
	  -c "PlenaryBustedDirectory tests/integration { minimal_init = 'tests/minimal_init.lua', sequential = true }"; \
	  rc=$$?; rm -rf "$$tmp"; exit $$rc

smoke:
	@for t in tests/smoke/*.sh; do [ -e "$$t" ] || continue; echo "== $$t"; bash "$$t" || exit 1; done

fmt:
	stylua .

check:
	stylua --check .
