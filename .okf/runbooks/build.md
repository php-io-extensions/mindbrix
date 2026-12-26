---
type: Runbook
title: Build, install, test
description: Building ext-mindbrix on macOS, running Pest, the native render check and the crash sweep.
resource: install-macos.sh
tags: [mindbrix, build, test]
status: draft
generated: { by: claude-opus/5.5, at: 2026-11-13T00:00:00Z }
---

# Build, install, test

1. Nothing to install first: mindbrix depends on no other extension. The tests join it with ext-appkit by address, so ext-appkit must be in the PHP that runs them.
2. `./install-macos.sh` → Homebrew `php@8.4` and `php@8.4-zts`; builds in a temp copy, signs ad hoc, writes `30-mindbrix.ini`.
3. `php --ri mindbrix` → version 0.12.1, Rasterizer `58ffc36`.
4. `composer install && php -d memory_limit=128M vendor/bin/pest` on both PHPs (Pest 5, ext-appkit 0.12). Gate commits on Pest's exit code.

Nothing is shown on screen: views render off-screen via `displayIfNeeded()`.

`tests/NativeRenderTest.php` compiles `tests/native/render.mm` from the extension's own sources (clang, ~20 s) and checks Metal and Core Graphics pixels, which appkit cannot read back.

`php tools/sweep.php`: every method × 5 argument sets, one child each, then a render of the touched scene through both paths; `--one Class::method:N` reruns one, `SWEEP_DEBUG=1` prints the exception a call answered.

Last sweep (2026-11-13, after the curve-subdivision fix): 425 calls, 0 failures. The run before the fix found 3 hangs, all that bug ([safety](/architecture/safety.md)).

# CI

`.github/workflows/ci.yml`: one job per macOS, on the runner its `RUNNER_MACOS_*` variable names. Sequoia builds and tests PHP 8.4, 8.5 and 8.6, NTS and ZTS; Tahoe and Golden Gate one PHP each (`.github/scripts/cells.sh`). PHP is the Homebrew keg and the ext-appkit bottle comes from the tap. A push to `main` reuses the default branch's successful run of the same commit; tag pushes start nothing, and no workflow publishes: a tag reaches users through Packagist and PIE. `.github/scripts/alone.php` proves each module loads and fills a scene with no other extension. The suite's PHP reads one ini folder through `PHPRC` and `PHP_INI_SCAN_DIR`, because the suite starts child PHPs. Modules are cached by their sources and the suite has a five-minute limit.

# PIE

`pie install php-io-extensions/mindbrix` builds for the PHP whose `bin` is first on `PATH`: PIE runs on it and `configure` takes its `php-config`. `--with-php-config` does not work for shivammathur's `php@8.4-zts` and `php@8.5-zts`, whose `php-config --php-binary` answers `NONE`.
