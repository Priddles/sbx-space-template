# Active only while an sbxenv file lists this kit, so having the directory changes nothing.
ifneq ($(strip $(shell grep -hE '^[[:space:]]*-[[:space:]]*\.sbx/kit-claude-remote-control' $(SBXENV_FILES) 2>/dev/null)),)

# Without the Remote Control setting, `claude remote-control` exits when it can't renew its
# credential, and it also exits when logged out. The login step only runs when no token is stored.
.PHONY: login

setup::
	@[ "$$(sbx settings get claude.remoteControl)" = true ] \
		|| sbx settings set claude.remoteControl true
	@sbx secret ls -g --service anthropic --json | grep -q '"anthropic"' \
		|| $(MAKE) --no-print-directory login

# Signs in to Claude inside the sandbox, creating it first if needed. sbx keeps the token on the
# host, so sandboxes created later start logged in.
login:
	@sbx inspect $(SANDBOX) >/dev/null 2>&1 || $(SBX_ENV) create $(SBXENV_FILES) $(ARGS)
	$(SBX_ENV) exec -it $(SBXENV_FILES) -- claude auth login

endif
