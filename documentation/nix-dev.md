# Development with Nix

A [Nix Flake](https://nixos.wiki/wiki/Flakes) is provided with a development shell that contains the dependencies that will be used in the development cycle. It also defines a package with the compiler that can be built at any time with `nix build` so that clean builds of the compiler can be easily set up.

In order to use this shell, make use of [direnv](https://wiki.nixos.org/wiki/Direnv) or run the following command:

```bash
nix develop
```

The development shell provides build tools without building anything, so following [./cmake-bootstrap](./cmake-bootstrap.md) and running Jakttest from the project root is still the intended way of setting up the development environment. The shell exports `CXX` and `CC`, and also `SERENITY_SOURCE_DIR` so you don't have to download it multiple times:

```bash
cmake -B build -G Ninja \
    -DSERENITY_SOURCE_DIR="$SERENITY_SOURCE_DIR" \
    -DJAKT_BOOTSTRAP_COMPILER="$BOOTSTRAP_COMPILER" \
    -DJAKT_BUILD_TESTING=OFF
cmake --build build
./build/bin/jakt -h
```

`BOOTSTRAP_COMPILER` is a Stage 0 build that Nix uses to build `jakttest`, and `stage1` when testing, so you can use it too! E.g. running the typecheck without running the whole build:

```bash
$BOOTSTRAP_COMPILER -c selfhost/main.jakt -R runtime
```

Here we set `JAKT_BUILD_TESTING=OFF` since `jakttest` is already available via the devshell:

```bash
jakttest -h
```


It is discouraged to include the default package of the flake as a build input to the shell; there's a [section on this document](#default-package-as-input-to-devshell) that outlines why.

## Running the compiler

If C++ compilation is desired, the `CXX` variable should be passed from the Nix shell into the compiler. For example, testing a single golden file would look like this:

```bash
jakttest -C $CXX samples/apps/json.jakt
```

And generating formatted C++ code into a test folder, then running the C++ compiler would look like this:

```bash
./build/bin/jakt -p -C $CXX samples/apps/json.jakt -B test-folder
```

Why `CXX`?: The C++ Jakt generates will have to link to the runtime that the compiler uses, i.e `build/runtime` if `cmake -B build` was used. Since we used a custom, wrapped compiler from the Nix shell to build it, we'll have to make sure we use the same compiler so that it can find the proper C++ headers & runtime libraries.


## Distribution build

The flake contains a Jakt build configuration meant as a distribution build:

```bash
nix build
./result/bin/jakt --help
```

## Running the complete test suite

The flake contains derivations to run the whole test suite for both Stage 1 and Stage 2 compilers. You can run them both (at the same time) with:

```bash
nix flake check -L --keep-going
```

where `-L` is to show the test logs. You may keep `--keep-going`  active so that both test suites are ran to completion. Right now it doesn't make a big difference because the derivations run all tests regardless of failures, and so they will have the same-ish turnaround time. 

Since Stage 2 depends on Stage 1, a rebuild of Stage 1 will also trigger a rebuild of Stage 2, which means the tests will run staggered, if at the same. If you're only interested in running one of the stage tests, you can use:

```bash
nix build .#checks.x86_64-linux.stage1 -L
```

replacing `x86_64-linux` with another Nix system name (e.g. `aarch64-darwin`) if your machine is different.

## Maintenance of the Nix Flake

Since Nix is not officially supported by the Serenity project, it is imperative that this feature does not demand attention from maintainers.

The build for the Jakt selfhosted compiler uses SerenityOS' standard library so it is expected that the repository hash is updated:

```bash
nix flake update serenity
```

## Default package as input to devshell

At a first glance, it may seem straightforward to include the distribution package in the shell so that development can start with more ease; however an attempt to do so made limitations apparent, which point towards three key ideas: a build directory is expected throughout the development cycle, a Nix build will discard the build directory, and any immediate solution that doesn't require explicit support will have a cache that is sensitive to seemingly unrelated changes. Due to this, it is recommended that the default package of the flake is kept as a distribution artifact rather than a development one.
