## Package builds and releases

### What we do

- Build and publish a small set of packages with CI workflows
- Current packages:
  - Bitwuzla shared libraries and headers
  - Boolector 3.2.2 shared library (DSO)
  - Icarus Verilog (`iverilog`, `vvp` binaries)
- Produce SHA-256 checksums and include upstream license files

### How we do it

- Workflows:
  - [Build and Release Bitwuzla](.github/workflows/build-and-release-bitwuzla.yml) builds and tests Rocky Linux 8 (x86_64) and macOS (arm64) archives.
  - `/.github/workflows/build-and-release-boolector.yml`
    - Debian 10 (amd64) and macOS 14 ARM64 builds; run tests; upload `.so`/`.dylib`; manual release aggregates artifacts
  - `/.github/workflows/build-and-release-iverilog.yml`
    - Debian 10 (amd64) build of `iverilog` and `vvp`; upload binaries; manual release publishes artifacts

### Bitwuzla releases

Run **Build and Release Bitwuzla** manually to publish both platforms. The default
is the pinned commit for [0.11.1](https://github.com/bitwuzla/bitwuzla/releases/tag/0.11.1).
Set `bitwuzla_ref` to another tag (such as `0.8.0`), branch or full commit SHA
to build that revision. The workflow resolves the ref once for both platforms.
Select `backfill` when publishing an older revision to preserve the repository's
current Latest release.

Release tags use `bitwuzla-binaries-<version>-<sha12>`. Each archive and its
top-level directory use `bitwuzla-<version>-<sha12>-<platform>`, where
`version` comes from Bitwuzla's Meson project and `sha12` is the first 12
characters of the upstream commit SHA. The release notes link to the full
commit. Different revisions can be extracted side by side.

Download the `.tar.gz` and its `.sha256` file into the same directory. For
the default Linux build, verify and unpack them with

```sh
name=bitwuzla-0.11.1-b57d38998d48-rocky8
sha256sum -c "$name.tar.gz.sha256"
tar -xzf "$name.tar.gz"
```

On macOS, use the `osx-arm64` archive and `shasum -a 256 -c`. Each archive
includes licenses, matching headers in `include/`, and shared libraries with
their original names and symlinks in `lib/`. Point the compiler and runtime
loader at the same revision. For example, to build a C program on Linux or macOS,

```sh
prefix="$PWD/$name"
cc -I"$prefix/include" example.c -L"$prefix/lib" -Wl,-rpath,"$prefix/lib" -lbitwuzla
```

For 0.10.0 and 0.11.1, download the accompanying
`<version>-<sha12>-symfpu.LICENSE-BSD` release asset for the full SymFPU
BSD terms. The archives for these releases include the short license notice.

Individual libraries are also available as
`lib<name>-<version>-<sha12>-<platform>.so` or `.dylib`, each with a
`.sha256` file. Use the archive if you need the headers or loader symlinks.
Standalone downloads must be renamed to match the library names your
application loads.

Bitwuzla 0.10.0 and 0.11.1 incorporate CaDiCaL and the three helper libraries
into `libbitwuzla`. Version 0.9.1 incorporates CaDiCaL and ships the helpers
(`libbitwuzlabb`, `libbitwuzlabv`, `libbitwuzlals`) separately. All three
versions require GMP 6.3+ and MPFR 4.2.1+ on the host
(`brew install gmp mpfr` on macOS). Stock Rocky 8 lacks `libmpfr.so.6`.
The [Rocky build script](scripts/setup-bitwuzla-rocky8.sh) shows how to build
both dependencies. Bitwuzla 0.8.0 uses GMP and ships the four companion
libraries separately in the archive. Existing releases with individual library
downloads keep their original URLs.

### Boolector and Icarus Verilog conventions

- Release tag
  - Boolector: `boolector-binaries-${git-ref-built}` (commit SHA of this repo)
  - Icarus Verilog: `iverilog-binaries-${IVERILOG_REF}` (upstream ref provided to workflow)
- Artifact filename: `${package-name}-${os-name}.${platform-ext}` (or no ext for executables)
  - Examples: `libboolector-debian10.so`, `libboolector-osx-arm64.dylib`, `iverilog-rocky8`, `vvp-rocky8`
- Checksum filename: `${artifact-filename}.sha256`
- License: include upstream `COPYING`/license file with each artifact set


