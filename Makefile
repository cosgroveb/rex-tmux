.DEFAULT_GOAL := help
.PHONY: help test site

help: ## Show available targets
	@awk 'BEGIN {FS = ":.*## "; printf "Available targets:\n"} \
	/^[a-zA-Z0-9][a-zA-Z0-9_-]*:.*## / {printf "  %-12s %s\n", $$1, $$2}' $(MAKEFILE_LIST)
	@printf '\nTests require Lua, Bash, tmux, Python 3, rex and jq.\n'
	@echo 'To include Amber, run make test AMBER_LUA=/path/to/amber.lua with amber on your PATH.'

test: ## Run the keybinding, tmux hook and installation tests
	lua tests/keybindings.lua
	bash tests/hooks.sh
	bash tests/install.sh manual
ifdef AMBER_LUA
	bash tests/install.sh amber
else
	@echo 'Skipping Amber. Set AMBER_LUA to include it.'
endif

site: $(patsubst docs/%.md,_site/%.html,$(wildcard docs/*.md)) ## Build the documentation in _site with Pandoc
	cp site/style.css _site/

_site/%.html: docs/%.md site/page.html site/links.lua
	mkdir -p _site
	pandoc -f gfm -t html5 --template=site/page.html --lua-filter=site/links.lua \
		-V "$*" -M pagetitle="$$(sed -n '1s/^# //p' $<)" -o $@ $<
