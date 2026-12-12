{lib}: let
  fs = lib.fileset;
  # Make discovers source files recursively; don't admit nested outputs.
  filesUnder = dir: suffixes:
    fs.fromSource (lib.cleanSourceWith {
      src = dir;
      filter = path: type: let
        name = baseNameOf path;
      in
        if type == "directory"
        then
          !(lib.hasPrefix "." name
            || lib.hasPrefix "result-" name
            || lib.elem name [
              "build"
              "dist"
              "node_modules"
              "result"
              "target"
              "tmp"
              "worktrees"
              "__pycache__"
            ])
        else type == "regular" && lib.any (suffix: lib.hasSuffix suffix name) suffixes;
    });
  nativeSuffixes = [".s" ".inc" ".c" ".h"];
  build = fs.unions [
    ../Makefile
    ../VERSION
    (filesUnder ../src nativeSuffixes)
    ../include/opcode_plugin.h

    # Vendored TLS and embedded assets.
    ../third_party/mbedtls_sources.txt
    ../third_party/mbedtls_glue.c
    ../third_party/mbedtls_opcode_config.h
    ../third_party/mbedtls/LICENSE
    ../third_party/cacert.pem
    (filesUnder ../third_party/mbedtls/include [".h"])
    (filesUnder ../third_party/mbedtls/library [".c" ".h"])
    ../runtime/catalog.json
    ../plugins/manifest.json
    (filesUnder ../plugins [".c" ".h"])
    ../tools/gen-assets.sh
    ../tools/gen-catalog.py
    ../tools/gen-plugins.py
    ../tools/arm64.py
  ];
  check = fs.unions [
    build
    (filesUnder ../tests [".s" ".inc" ".sh" ".py" ".expected" ".wire" ".rsc"])
    # Checked-in loopback TLS fixtures, not a wildcard for keys or certs.
    ../tests/data/tls_test_cert.pem
    ../tests/data/tls_test_key.pem
    ../tools/check-macho.sh
  ];
  gateFiles = gate:
    if lib.filesystem.pathIsDirectory gate
    then filesUnder gate nativeSuffixes
    else fs.maybeMissing gate;
in {
  inherit build check;
  tidy = fs.union build ../.clang-tidy;

  # targets.sh resolves its probes relative to itself. Keep the workflows and
  # only the selected source files at the existing gate paths.
  targets = gates:
    fs.unions ([
        ../tools/targets.sh
        ../.github/workflows/ci.yml
        ../.github/workflows/release.yml
      ]
      ++ map gateFiles gates);
}
