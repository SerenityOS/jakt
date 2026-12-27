{
  llvm,
  serenity,
  cmake,
  ninja,
  pkg-config,
  python3,
}:

llvm.stdenv.mkDerivation {
  name = "jakt-unwrapped";
  src = ./.;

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
  ];
}
