{
  pkgs,
  llvm,
  jakt, # used for buildInputs.
  stage0,
  jakttest,
  serenity,
}:

pkgs.mkShell.override { stdenv = llvm.stdenv; } {
  packages =
    let
      inherit (jakt.unwrapped) buildInputs nativeBuildInputs;
    in
    buildInputs
    ++ nativeBuildInputs
    ++ [
      jakttest
      pkgs.python3
    ];

  # export the serenity source dir we downloaded.
  SERENITY_SOURCE_DIR = "${serenity}";
  BOOTSTRAP_COMPILER = "${stage0}/bin/jakt";

  # The `clang` and `clang++` exported by `llvm.stdenv` don't know
  # where to find libraries so they can't compile things properly for us.
  # We have to use the wrapped compilers.
  shellHook = ''
    export CC=${llvm.stdenv.cc}/bin/clang
    export CXX=${llvm.stdenv.cc}/bin/clang++
  '';

}
