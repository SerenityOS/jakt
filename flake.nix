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
      passthru.serenity = serenity;
    }) {};
  in {
    packages.jakt-unwrapped = jakt.unwrapped;
    packages.jakt = jakt;
    packages.default = jakt;

    # using LLVM stdenv we get Clang in $CC, $CXX + clang-format
    devShells.default = (pkgs.mkShell.override { stdenv = llvm.stdenv; }) {
      packages = let
        inherit (jakt.unwrapped) buildInputs nativeBuildInputs;
      in buildInputs ++ nativeBuildInputs
        # add python3 so that Jakttest can run
         ++ [ pkgs.python3 ];

      # export the serenity source dir we downloaded.
      SERENITY_SOURCE_DIR = "${serenity}";

      # The `clang` and `clang++` exported by `llvm.stdenv` don't know
      # where to find libraries so they can't compile things properly for us.
      # We have to use the wrapped compilers.
      shellHook = ''
        export CC=${llvm.stdenv.cc}/bin/clang
        export CXX=${llvm.stdenv.cc}/bin/clang++
      '';

      # TODO: make `jakttest/default.nix` and pass `jakt` to it as a parameter.
      # Depends on `jakt`, which means it will be rebuilt, but it should at least work automatically for now.
      # TODO: move `jakt` definition to `jakt.nix` (jakt-unwrapped)


    };
  });
}
