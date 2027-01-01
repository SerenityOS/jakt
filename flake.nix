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

        stage0 = pkgs.callPackage ./bootstrap { inherit pkgs llvm serenity; };
        stage1 = pkgs.callPackage ./jakt.nix {
          inherit
            pkgs
            llvm
            serenity
            stage0
            ;
        };
        jakt = stage1;
        jakttest = pkgs.callPackage ./jakttest {
          inherit
            pkgs
            llvm
            serenity
            stage0
            ;
        };
        stage2 = pkgs.callPackage ./selfhost-staging.nix {
          inherit pkgs jakt;
          withClangCppImport = true;
        };
        test-jakt =
          name: jakt:
          pkgs.runCommand name
            {
              src = pkgs.lib.fileset.toSource {
                root = ./.;
                fileset = pkgs.lib.fileset.unions [
                  ./selfhost
                  ./tests
                  ./samples
                ];
              };
              nativeBuildInputs = [
                jakt
                jakttest
              ];
            }
            ''
              set -e
              # FIXME: Jakt doesn't replace `-` with `_` for namespacing so "jakt-unwrapped" from the whole path
              # gets inserted into C++, which is invalid C++. So we have to set up an environment like this such that
              # Jakt sees only relative paths.
              mkdir work
              cd work
              cp -R --no-preserve=mode "$src/." .
              cp -RL "${jakt}/include/runtime" ./runtime
              test -r runtime/AK/Forward.h
              # TODO: add a verbose [ PASS ] print to jakt for a non-interactive log.
              jakttest -b "${jakt}" -C "${jakt.llvm.stdenv.cc}/bin/clang++" --non-interactive
              touch "$out"
            '';
      in
      {
        packages = {
          default = stage1;
          inherit
            jakt
            stage0
            stage1
            stage2
            jakttest
            ;
        };

        # using LLVM stdenv we get Clang in $CC, $CXX + clang-format
        devShells.default = import ./dev-shell.nix {
          inherit
            pkgs
            serenity
            jakt
            stage0
            llvm
            jakttest
            ;
        };
        # nixfmt-tree is the same as nixfmt-rfc-style (Nix RFC 166) and walks the directory tree.
        formatter = pkgs.nixfmt-tree;
        checks.stage1 = test-jakt "test-stage1" stage1;
        checks.stage2 = test-jakt "test-stage2" stage2;
      }
    );
}
