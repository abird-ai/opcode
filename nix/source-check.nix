# File-name checks only; no build or file contents needed.
{
  lib,
  files,
}: let
  relative = path: lib.removePrefix "${toString ../.}/" (toString path);
  paths = lib.mapAttrs (_: set: map relative (lib.fileset.toList set)) files;
  contains = selected: lib.all (path: lib.elem path selected);
  output = path:
    builtins.match "(.*/)?(build|target|dist|tmp|node_modules|[.]cache|[.]direnv|worktrees|result(-[^/]*)?|__pycache__)/.*" path != null;
in
  assert lib.assertMsg (contains paths.build [
    "Makefile"
    "src/opcode.inc"
    "src/plat/linux/sys.s"
    "third_party/cacert.pem"
    "third_party/mbedtls_sources.txt"
    "third_party/mbedtls/include/mbedtls/ssl.h"
    "plugins/example_c/plugin.c"
    "runtime/catalog.json"
    "tools/gen-assets.sh"
    "tools/gen-catalog.py"
    "tools/gen-plugins.py"
  ]) "opcode: missing Make build inputs";
  assert lib.assertMsg (contains paths.check [
    "tests/run.sh"
    "tests/str_test.s"
    "tests/data/str_test.expected"
    "tests/data/agent_replay.wire"
    "tests/data/tls_test_key.pem"
    "tests/scripts/tui.rsc"
    "tools/check-macho.sh"
  ]) "opcode: missing Make check inputs";
  assert lib.assertMsg (contains paths.targets [
      "tools/targets.sh"
      ".github/workflows/ci.yml"
      ".github/workflows/release.yml"
    ]
    && !(lib.any (path: lib.elem path paths.targets) ["Makefile" "src/opcode.inc" "tests/run.sh"])) "opcode: wrong targets helper context";
  assert lib.assertMsg (!(lib.any (lib.hasPrefix "tests/") paths.build)) "opcode: test file in build source";
  assert lib.assertMsg (!(lib.any output (paths.check ++ paths.targets))) "opcode: output in Make source"; true
