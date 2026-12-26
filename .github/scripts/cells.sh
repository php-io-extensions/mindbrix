#!/bin/bash
# Builds the extension for each PHP given, loads it, and runs the suite on each, in one job:
#
#   EXTENSION=mindbrix bash .github/scripts/cells.sh "8.4:nts 8.4:zts 8.5:nts"
#
# A cell is <major.minor>:<nts|zts>. Each PHP is the Homebrew keg a user installs: php@<series>
# from Homebrew, php@<series>-zts from shivammathur/php. A keg that is already there is used as
# it is; a missing one is installed. The extensions the suite needs are the ext-* entries under
# require-dev in composer.json, each installed from php-io-extensions/tap as a user gets it.
# Nothing but the extension under test is compiled here, and a module already in MODULES_DIR
# (restored from the workflow's cache) is not compiled again.
#
# The suite's PHP reads one ini folder made here and nothing else of the machine's, through
# PHPRC and PHP_INI_SCAN_DIR, so the PHP processes the suite starts load the same extensions.
# The suite renders off-screen with Metal in the session the runner is logged in to.
set -euo pipefail

CELLS="${1:?usage: cells.sh \"<major.minor>:<nts|zts> ...\"}"
EXTENSION="${EXTENSION:?EXTENSION names the extension under test, such as mindbrix}"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
WORK="${RUNNER_TEMP:-$(mktemp -d)}/cells"
MODULES="${MODULES_DIR:-$WORK/modules}"
SUMMARY="${GITHUB_STEP_SUMMARY:-/dev/null}"

export PATH="/opt/homebrew/bin:$PATH"
export HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_ENV_HINTS=1
PREFIX="$(brew --prefix)"
mkdir -p "$WORK" "$MODULES"

printf '| PHP | Build | Suite | Result |\n|---|---|---|---|\n' >> "$SUMMARY"

installed=""
for cell in $CELLS; do
    series="${cell%%:*}"
    ts="${cell##*:}"
    [[ "$ts" == nts || "$ts" == zts ]] || { echo "$cell: the part after the colon is nts or zts" >&2; exit 1; }
    keg="php@$series"
    suffix=""
    if [[ "$ts" == zts ]]; then
        keg="php@$series-zts"
        suffix="-zts"
    fi
    bin="$PREFIX/opt/$keg/bin"

    echo "::group::PHP $series $ts"
    if [[ ! -x "$bin/php" ]]; then
        if [[ "$ts" == zts ]]; then
            brew install --quiet "shivammathur/php/$keg"
        else
            brew install --quiet "$keg"
        fi
    fi

    # A cell that got another PHP would pass while testing nothing it claims to.
    PHP_SERIES="$series" PHP_TS="$ts" "$bin/php" -n -r '
        $ts = PHP_ZTS ? "zts" : "nts";
        if (PHP_MAJOR_VERSION.".".PHP_MINOR_VERSION !== getenv("PHP_SERIES") || $ts !== getenv("PHP_TS")) {
            fwrite(STDERR, "Expected PHP ".getenv("PHP_SERIES")." ".getenv("PHP_TS").", got ".PHP_VERSION." ".$ts.PHP_EOL);
            exit(1);
        }
        echo "PHP ", PHP_VERSION, " ", $ts, PHP_EOL;'

    built="$MODULES/$series-$ts/$EXTENSION.so"
    started=$SECONDS
    if [[ -f "$built" ]]; then
        build_note="cached"
    else
        tree="$WORK/tree-$series-$ts"
        rm -rf "$tree"
        mkdir -p "$tree"
        rsync -a --exclude .git --exclude vendor "$ROOT/" "$tree/"
        if ! (cd "$tree" && "$bin/phpize" && ./configure "--enable-$EXTENSION" --with-php-config="$bin/php-config" \
            && make -j"$(sysctl -n hw.ncpu)") > "$WORK/build-$series-$ts.log" 2>&1; then
            tail -60 "$WORK/build-$series-$ts.log" >&2
            echo "The build failed for PHP $series $ts" >&2
            exit 1
        fi
        mkdir -p "$(dirname "$built")"
        cp "$tree/modules/$EXTENSION.so" "$built"
        build_note="$((SECONDS - started)) s"
    fi

    # The module loads and works with no other extension beside it, as it does for a user who
    # installs it alone: alone.php uses it that way and exits 0.
    "$bin/php" -n -d "extension=$built" --ri "$EXTENSION" | sed -n '1,4p'
    (cd "$ROOT" && "$bin/php" -n -d "extension=$built" .github/scripts/alone.php) \
        || { echo "PHP $series $ts: the module does not work with no other extension loaded" >&2; exit 1; }

    # This cell's ini folder: an empty php.ini, then the suite's extensions from the tap and the module built here.
    ini="$WORK/ini-$series-$ts"
    rm -rf "$ini"
    mkdir -p "$ini/conf.d"
    : > "$ini/php.ini"
    while IFS= read -r name; do
        [[ -n "$name" ]] || continue
        formula="php$series$suffix-${name//_/-}"
        module="$PREFIX/opt/$formula/$name.so"
        if [[ ! -f "$module" ]]; then
            brew install --quiet "php-io-extensions/tap/$formula" < /dev/null
        fi
        [[ -f "$module" ]] || { echo "$formula installed no $name.so at $module" >&2; exit 1; }
        echo "extension=$module" >> "$ini/conf.d/20-$name.ini"
    done < <(cd "$ROOT" && "$bin/php" -n -r '
        $composer = json_decode(file_get_contents("composer.json"), true, 512, JSON_THROW_ON_ERROR);
        foreach (array_keys($composer["require-dev"] ?? []) as $package) {
            if (str_starts_with($package, "ext-")) {
                echo substr($package, 4), PHP_EOL;
            }
        }')
    echo "extension=$built" > "$ini/conf.d/30-$EXTENSION.ini"
    export PHPRC="$ini" PHP_INI_SCAN_DIR="$ini/conf.d"

    # Composer resolves the suite once, on the first PHP; every later PHP checks it can run it.
    command -v composer > /dev/null || brew install --quiet composer
    if [[ -z "$installed" ]]; then
        (cd "$ROOT" && "$bin/php" "$(command -v composer)" install --no-interaction --no-progress)
        installed=yes
    else
        (cd "$ROOT" && "$bin/php" "$(command -v composer)" check-platform-reqs --no-interaction --quiet)
    fi

    started=$SECONDS
    result=passed
    # The suite takes seconds. One that has not ended in five minutes is hung: it is stopped here,
    # with its output so far, and does not hold the runner until the job's own limit. macOS has
    # no timeout command; perl's alarm ends the PHP it becomes.
    (cd "$ROOT" && perl -e 'alarm shift; exec @ARGV or die "cannot run $ARGV[0]: $!"' 300 "$bin/php" -d memory_limit=128M vendor/bin/pest --ci) || result=failed
    unset PHPRC PHP_INI_SCAN_DIR
    printf '| %s %s | %s | %s s | %s |\n' "$series" "$ts" "$build_note" "$((SECONDS - started))" "$result" >> "$SUMMARY"
    echo "::endgroup::"
    [[ "$result" == passed ]] || { echo "The suite failed on PHP $series $ts" >&2; exit 1; }
done
