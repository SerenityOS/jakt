{
  description = "The Jakt Programming Language";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    utils.url = "github:numtide/flake-utils";
    serenity = {
      url = "github:serenityos/serenity";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, utils, serenity }: utils.lib.eachDefaultSystem (system: let
    pkgs = import nixpkgs { inherit system; };
    llvm = pkgs.llvmPackages_21;

    jakt = pkgs.callPackage ({ callPackage, symlinkJoin, makeWrapper }: let
      jakt-unwrapped = callPackage ./jakt.nix { inherit llvm serenity; };
    in symlinkJoin {
      name = "jakt";

      paths = [ jakt-unwrapped ];
      nativeBuildInputs = [ makeWrapper ];

      postBuild = ''
        wrapProgram $out/bin/jakt_stage0 \
          --prefix PATH : ${llvm.clang}/bin

        wrapProgram $out/bin/jakt_stage1 \
          --prefix PATH : ${llvm.clang}/bin
      '';

      passthru.unwrapped = jakt-unwrapped;
    }) {};
  in {
    packages.jakt-unwrapped = jakt.unwrapped;
    packages.jakt = jakt;
    packages.default = jakt;

    devShells.default = (pkgs.mkShell.override { stdenv = llvm.stdenv; }) {
      packages = let
        inherit (jakt.unwrapped) buildInputs nativeBuildInputs;
      in buildInputs ++ nativeBuildInputs
        # add python3 so that Jakttest can run
         ++ [ pkgs.python3 ];

      # export the Nix-wrapped versions so that CMake uses Clang's C++ libraries for compilation.
      # Otherwise it tries to mix it with GCC and doesn't link its test programs.
      # Use a shellHook to override Nix's shell hook, which sets CC=clang with no explicit path.
      shellHook = ''
        export CC="${llvm.stdenv.cc}/bin/clang"
        export CXX="${llvm.stdenv.cc}/bin/clang++"
      '';


    };
  });
}
