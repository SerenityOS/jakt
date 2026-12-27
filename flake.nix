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

        jakt = pkgs.callPackage ./jakt.nix { inherit pkgs serenity; };
      in
      {
        packages.jakt-unwrapped = jakt.unwrapped;
        packages.jakt = jakt;
        packages.default = jakt;

        # using LLVM stdenv we get Clang in $CC, $CXX + clang-format
        devShells.default = import ./dev-shell.nix {
          inherit
            pkgs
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
