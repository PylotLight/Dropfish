# M0 Mac acceptance checklist

Mark PASS/FAIL with date, machine/OS, compiler version, and source commit.

- [ ] Exact upstream tag matches lock, patch applies without conflicts.
- [ ] Build succeeds from a fresh checkout; no hand-edited cache.
- [ ] Normal terminal opens the user's login shell; command output and keyboard work.
- [ ] From Finder/another app, ctrl+grave opens a floating top-aligned window; again
      hides and restores previous app. Test alternate chord if already claimed.
- [ ] Run a long-lived benign command, hide for 10 seconds and show; same process,
      pane, scrollback. Normal windows still work.
- [ ] Window spans approx. 96% visible width and 70% visible height; not under menu
      bar/notch or clipped. Verify different external/Retina displays.
- [ ] Glass actually blurs underlying content on the real Mac; text remains opaque
      and readable. Check light/dark backgrounds and accessibility settings.
- [ ] Cmd+T/Cmd+D, selection, clipboard, scrollback search, Unicode/IME/TUI apps
      (e.g. vim, tmux) and normal shell completion behave normally.
- [ ] Closing/hiding differs from quitting. Confirm quit with running jobs.
- [ ] Global hotkey releases after quitting; existing iTerm settings untouched.
- [ ] Measure baseline with no shell output and sustained benign output:
      warm toggle p95 <100ms (target), cold first frame <300ms (target,
      excluding shell startup), input within 1–2 refresh intervals normal
      / under 50ms burst, hidden idle <0.5% CPU (target). Record tool,
      device, refresh rate, samples; these are not measured results yet.
