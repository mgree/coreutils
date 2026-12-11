#!/usr/bin/env bash
# spell-checker:ignore readelf libcrypto libsystemd
#
# Checks an install made with `make install MULTICALL=y MULTICALL_SPLIT=y`:
#
#   util/check-multicall-split.sh BINDIR [PROG_PREFIX]
#
# - `coreutils` doesn't link the libraries that only coreutils-extra needs;
# - each utility's link points at the binary that contains it;
# - `coreutils --list` lists every utility, including forwarded ones;
# - `coreutils <util>` forwards to coreutils-extra for its utilities.

set -u

BINDIR=${1:?usage: $0 BINDIR [PROG_PREFIX]}
PREFIX=${2:-}
CORE="$BINDIR/${PREFIX}coreutils"
EXTRA="$BINDIR/${PREFIX}coreutils-extra"
fail=0
err() {
    echo "FAIL: $*" >&2
    fail=1
}

[ -x "$CORE" ] || { echo "no $CORE" >&2; exit 2; }
[ -x "$EXTRA" ] || { echo "no $EXTRA" >&2; exit 2; }

# The point of the split: coreutils must not pull these in, e.g., through a
# uucore feature that gets unified into the core build.
for lib in libssl libcrypto libsystemd; do
    if readelf -d "$CORE" | grep -q "NEEDED.*\[$lib\."; then
        err "$CORE links $lib"
    fi
done

core_list=$("$CORE" --list) || err "$CORE --list failed"
for util in $("$EXTRA" --list); do
    # links point at the binary that has the utility
    link="$BINDIR/$PREFIX$util"
    if [ -e "$link" ] && ! [ "$link" -ef "$EXTRA" ]; then
        err "$link isn't a link to $EXTRA"
    fi
    # coreutils lists it, and forwards to coreutils-extra
    grep -qx "$util" <<<"$core_list" || err "$CORE --list doesn't list $util"
    if ! "$CORE" "$util" --version >/dev/null 2>&1; then
        err "$CORE $util doesn't run"
    fi
done

# forwarding passes arguments and stdin through, and keeps the exit status
want=$(printf 'abc' | "$EXTRA" md5sum)
got=$(printf 'abc' | "$CORE" md5sum)
[ "$got" = "$want" ] || err "forwarded md5sum: got '$got', want '$want'"
"$CORE" md5sum /nonexistent >/dev/null 2>&1
[ $? -eq 1 ] || err "forwarded md5sum of a missing file didn't exit 1"
"$CORE" --coreutils-prog=md5sum </dev/null >/dev/null ||
    err "$CORE --coreutils-prog=md5sum doesn't run"

# and core utilities still run from coreutils
[ "$("$CORE" echo ok)" = ok ] || err "$CORE echo doesn't run"

if [ $fail -eq 0 ]; then
    echo "OK: $CORE and $EXTRA are split as expected"
fi
exit $fail
