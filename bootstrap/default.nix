{
  pkgs,
  llvm,
  serenity,
}:

llvm.stdenv.mkDerivation {

  # Bootstrap can only execute -S, but we can make use of the Nix store
  # to cache the build and use it for dev and building
  # TODO: enable building Jakttest with bootstrap compiler other than built by CMakeLists.txt

  pname = "jakt-stage0";
  name = "jakt-stage0";
  version = "0.0.1";
  src = pkgs.lib.fileset.toSource {
    root = ../.;
    fileset = pkgs.lib.fileset.unions [
      ./.
      ../CMakeLists.txt
      ../cmake
    ];
  };

  nativeBuildInputs = [ pkgs.makeWrapper ];
  buildInputs = [
    pkgs.python3
    pkgs.cmake
    pkgs.ninja
  ];

  cmakeFlags = [
    "-DCMAKE_CXX_COMPILER=${llvm.clang}/bin/clang++"
    "-DSERENITY_SOURCE_DIR=${serenity}"
    "-DCMAKE_INSTALL_BINDIR=bin"
    "-DJAKT_BUILD_TESTING=OFF"
    # use final stage = 0 so that CMake only pulls bootstrap.
    "-DFINAL_STAGE=0"
  ];

  passthru = { inherit llvm; };

}
