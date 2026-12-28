{ pkgs, llvm, serenity, stage0 ? null }:

let usingStage0 = stage0 != null; in

llvm.stdenv.mkDerivation {

  # NOTE: Jakttest builds with stage0 to avoid having a dependency on `selfhost` code.
  # This way, the Jakttest binary isn't recompiled with every edit to `selfhost`, which
  # makes it usable in the devshell.
  # Will still be rebuilt (with stage0) when files are added to `SELFHOST_SOURCES` due to a
  # `CMakeLists.txt` change, but it will not rely on the edited code.
  #
  # Jakttest shares the runtime code with selfhost, the up-to-date `runtime`, for now.
  # TODO: Export stage0's runtime and build Jakttest with it.

  pname = "jakttest";
  name = "jakttest";
  version = "0.0.1";
  # Jakttest builds with stage0, which can only do -S.
  # CMake knows how to handle that through add_jakt_executable.
  src = pkgs.lib.fileset.toSource {
      root = ../.;
      fileset = pkgs.lib.fileset.unions [
          ./.
          ../bootstrap
          ../CMakeLists.txt
          ../cmake
          ../runtime
      ];
  };

  nativeBuildInputs = [  pkgs.makeWrapper  ];
  buildInputs = [ pkgs.python3 pkgs.cmake pkgs.ninja ];

  cmakeFlags = [
    "-DCMAKE_CXX_COMPILER=${llvm.clang}/bin/clang++"
    "-DSERENITY_SOURCE_DIR=${serenity}"
    "-DCMAKE_INSTALL_BINDIR=bin"
    "-DJAKT_BUILD_TESTING=ON"
    # use final stage = 0 so that CMake only pulls bootstrap.
    "-DFINAL_STAGE=0"
    "-DCMAKE_SKIP_INSTALL_RULES=ON" # we do our own custom install anyway.
  ] ++ pkgs.lib.optional usingStage0 "-DJAKT_BOOTSTRAP_COMPILER=${stage0}/bin/jakt";


  installPhase = ''
    runHook preInstall
    install -Dm755 bin/jakttest "$out/bin/jakttest"
    install -Dm644 $src/jakttest/run_one.py "$out/libexec/jakttest/run_one.py"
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

  passthru = { inherit llvm; };

}
