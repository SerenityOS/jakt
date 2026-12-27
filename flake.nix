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

  outputs =
    {
      self,
      nixpkgs,
      utils,
      serenity,
    }:
    utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs { inherit system; };
        llvm = pkgs.llvmPackages_21;

        jakt = pkgs.callPackage (
          {
            callPackage,
            symlinkJoin,
            makeWrapper,
          }:
          let
            jakt-unwrapped = callPackage ./jakt.nix { inherit llvm serenity; };
          in
          symlinkJoin {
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
          }
        ) { };
      in
      {
        packages.jakt-unwrapped = jakt.unwrapped;
        packages.jakt = jakt;
        packages.default = jakt;

        # using LLVM stdenv we get Clang in $CC, $CXX + clang-format
        devShells.default = import ./dev-shell.nix {
          inherit
            pkgs
            llvm
            serenity
            jakt
            ;
        };
        # nixfmt-tree is the same as nixfmt-rfc-style (Nix RFC 166) and walks the directory tree.
        formatter = pkgs.nixfmt-tree;

        # TODO: make `jakttest/default.nix` and pass `jakt` to it as a parameter.
        # Depends on `jakt`, which means it will be rebuilt, but it should at least work automatically for now.
        # TODO: move `jakt` definition to `jakt.nix` (jakt-unwrapped)

      }
    );
}
