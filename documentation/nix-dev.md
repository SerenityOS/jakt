# Development with Nix

A [Nix Flake](https://nixos.wiki/wiki/Flakes) is provided with a development shell that contains the dependencies that will be used in the development cycle. It also defines a package with the compiler that can be built at any time with `nix build` so that clean builds of the compiler can be easily set up.

In order to use this shell, make use of [direnv](https://wiki.nixos.org/wiki/Direnv) or run the following command:

```bash
nix develop
```

The development shell provides build tools without building anything, so following [./cmake-bootstrap](./cmake-bootstrap.md) and running Jakttest from the project root is still the intended way of setting up the development environment. The shell exports `CMAKE_CXX_COMPILER`:

```bash
cmake -B build -G Ninja -DCMAKE_CXX_COMPILER="$CMAKE_CXX_COMPILER"
cmake --build build
./build/bin/jakt -h
```


It is discouraged to include the default package of the flake as a build input to the shell; there's a [section on this document](#default-package-as-input-to-devshell) that outlines why.

## Distribution build

The flake contains a Jakt build configuration meant as a distribution build:

```bash
nix build
./result/bin/jakt --help
```



## Maintenance of the Nix Flake

Since Nix is not officially supported by the Serenity project, it is imperative that this feature does not demand attention from maintainers.

The build for the Jakt selfhosted compiler uses SerenityOS' standard library so it is expected that the repository hash is updated:

```bash
nix flake update serenity
```

## Default package as input to devshell

At a first glance, it may seem straightforward to include the distribution package in the shell so that development can start with more ease; however an attempt to do so made limitations apparent, which point towards three key ideas: a build directory is expected throughout the development cycle, a Nix build will discard the build directory, and any immediate solution that doesn't require explicit support will have a cache that is sensitive to seemingly unrelated changes. Due to this, it is recommended that the default package of the flake is kept as a distribution artifact rather than a development one.
