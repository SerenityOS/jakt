{
  pkgs,
  llvm,
  serenity,
  cmake,
  ninja,
  pkg-config,
  python3,
  stage0 ? null,

  callPackage,
  symlinkJoin,
  makeWrapper,
}:

let
  usingStage0 = stage0 != null;
  jakt-unwrapped = llvm.stdenv.mkDerivation {
    name = "jakt-unwrapped";
    src = pkgs.lib.fileset.toSource {
      root = ./.;
      fileset = pkgs.lib.fileset.unions [
        ./CMakeLists.txt
        ./cmake
        ./bootstrap/stage0
        ./selfhost
        ./runtime
      ];
    };

    nativeBuildInputs = [
      cmake
      ninja
      llvm.clang
    ];

    buildInputs = [
      # cpp import processors
      llvm.libclang
      llvm.llvm.dev
    ];

    cmakeFlags = [
      "-DCMAKE_CXX_COMPILER=${llvm.clang}/bin/clang++"
      "-DSERENITY_SOURCE_DIR=${serenity}"
      "-DCMAKE_INSTALL_BINDIR=bin"
      "-DJAKT_BUILD_TESTING=OFF"
      "-DCPP_AUTO_IMPORT_PROCESSOR=clang"
    ]
    ++ pkgs.lib.optional usingStage0 "-DJAKT_BOOTSTRAP_COMPILER=${stage0}/bin/jakt";
  };

in

symlinkJoin {
  name = "jakt";

  paths = [ jakt-unwrapped ];
  nativeBuildInputs = [ makeWrapper ];

  postBuild = ''
    wrapProgram $out/bin/jakt_stage1 \
      --prefix PATH : ${llvm.clang}/bin
  '';

  passthru.unwrapped = jakt-unwrapped;
  passthru.serenity = serenity;
  passthru.llvm = llvm;
}
