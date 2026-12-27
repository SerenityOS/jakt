{
  pkgs,
  jakt,
  withClangCppImport ? false,
}:

let
  inherit (jakt) llvm;

  clang = "${llvm.stdenv.cc}/bin/clang++";
  clangHeaders = "${pkgs.lib.getDev llvm.libclang}/include";
  clangLib = "${pkgs.lib.getLib llvm.libclang}/lib";

in

# build Jakt given another Jakt compiler. Meant for staged builds, which means it will symlink the runtime instead
# of installing a new one.
llvm.stdenv.mkDerivation {
  name = "jakt";
  pname = "jakt";
  version = "0.0.1";
  src = ./selfhost;

  buildInputs = pkgs.lib.optionals withClangCppImport [
    llvm.libclang
    llvm.llvm.dev
  ];
  nativeBuildInputs = [
    jakt
    pkgs.makeWrapper
  ];
  dontConfigure = true;

  buildPhase = ''
    runHook preBuild
    mkdir -p build/exports
    # FIXME: same relative path thing as in flake.nix
    mkdir work
    cd work
    cp -R --no-preserve=mode "$src/." .
    cp -RL "${jakt}/include/runtime" ./runtime
    importArgs=(--config jakt.cpp_import.processor=none)
    ${pkgs.lib.optionalString withClangCppImport ''
      resourceDir="$("${clang}" -print-resource-dir)"
      importArgs=(
        --config jakt.cpp_import.processor=clang
        --config "jakt.cpp_import.processor.clang.resource_dir=$resourceDir"
        -I "${clangHeaders}"
        -I "${llvm.llvm.dev}/include"
        -L "${clangLib}" -l clang
      )
    ''}

    # FIXME: -I PWD is required so that cpp_import/common.jakt is correctly resolved.
    # For some reason Jakt attempts work/cpp_import/cpp_import/common.jakt.
    "${jakt}/bin/jakt" main.jakt \
      -B build -E build/exports -o jakt \
      -C "${clang}" \
      -R "$PWD/runtime" \
      -I "$PWD" \
      --runtime-library-path "${jakt}/lib" \
      "''${importArgs[@]}"

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 build/jakt "$out/bin/jakt"
    mkdir -p "$out/include"
    ln -s "${jakt}/include/runtime" "$out/include/runtime"
    ln -s "${jakt}/lib" "$out/lib"
    wrapProgram $out/bin/jakt \
        --prefix PATH : "${pkgs.lib.makeBinPath [ llvm.stdenv.cc ]}"
    runHook postInstall
  '';

  passthru = { inherit llvm; };

}
