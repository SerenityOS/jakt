{ pkgs, jakt }:

let
  inherit (jakt) llvm;
in

llvm.stdenv.mkDerivation {

  # NOTE: Depends on `jakt`, which means it will be rebuilt when changing `selfhost`,
  # but it should at least work automatically for now.

  pname = "jakttest";
  name = "jakttest";
  version = "0.0.1";
  src = ./.;

  nativeBuildInputs = [
    jakt
    pkgs.makeWrapper
  ];
  buildInputs = [ pkgs.python3 ];
  dontConfigure = true;

  buildPhase = ''
    runHook preBuild
    mkdir -p build/exports
    cpp_files_flags=$(find -type f -name '*.cpp' -exec realpath {} \; | sed 'i-X' | xargs echo)

    jakt -C "${llvm.stdenv.cc}/bin/clang++" -B build -E build/exports \
        -I "$PWD" \
        $cpp_files_flags \
        jakttest.jakt

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 build/jakttest "$out/bin/jakttest"
    install -Dm644 run_one.py "$out/libexec/jakttest/run_one.py"
    # wrap jakttest so that it finds the wrapped clang++ and python3
    wrapProgram "$out/bin/jakttest" \
        --prefix PATH : "${
          pkgs.lib.makeBinPath [
            llvm.stdenv.cc
            pkgs.python3
          ]
        }" \
        --add-flag --py-script-location --add-flag "$out/libexec/jakttest/run_one.py"

    runHook postInstall
  '';

}
