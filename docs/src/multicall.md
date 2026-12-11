# Multi-call binary

uutils includes a multi-call binary from which the utils can be invoked. This
reduces the binary size of the binary and can be useful for portability.

The first argument of the multi-call binary is the util to run, after which
the regular arguments to the util can be passed.

```shell
coreutils [util] [util options]
```

The `--help` flag will print a list of available utils.

## Example

```shell
coreutils ls -l
```

## Splitting by native libraries

Some utilities can be built with features that link native libraries:
OpenSSL for the checksum utilities (`openssl`) and libsystemd for `pinky`,
`uptime`, `users`, and `who` (`feat_systemd_logind`). In a single multicall
binary, every utility then loads those libraries on every run, which makes
startup noticeably slower.

To avoid that, build two multicall binaries: `coreutils`, and
`coreutils-extra` with the utilities that use those features:

```shell
make install MULTICALL=y MULTICALL_SPLIT=y EXTRA_FEATURES="openssl feat_systemd_logind"
```

Each utility is installed as a link to the binary that contains it.
`coreutils md5sum` still works: `coreutils` runs `coreutils-extra` from the
same directory for those utilities. Pass the features for the extra
utilities in `EXTRA_FEATURES`, not `CARGOFLAGS`, which applies to both
builds. `util/check-multicall-split.sh` checks an installed split.
