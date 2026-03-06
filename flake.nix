{
  description = "topiary-yuck flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
    topiary = {
      url = "github:topiary/topiary";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      flake-utils,
      ...
    } @ inputs:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs { inherit system; };

        inherit (pkgs) lib;

        topiaryLib = inputs.topiary.outputs.lib."${system}";
        languagesConfig = topiaryLib.prefetchLanguagesFile ./languages.ncl;

        package = { withBuiltGrammars ? false }: pkgs.stdenvNoCC.mkDerivation (finalAttrs: {
          pname = "topiary-yuck";
          version = "0.1.1";

          src = ./.;

          nativeBuildInputs = with pkgs; [
            makeWrapper
          ];

          buildInputs = with pkgs; [
            topiary
          ];

          installPhase = let
            languagesConfigName =
              if withBuiltGrammars
              then "languages.json"
              else "languages.ncl";
            languagesConfigFile =
              if withBuiltGrammars
              then languagesConfig
              else "$src/languages.ncl";
          in
            ''
              mkdir -p $out/{bin,share}
              makeWrapper ${lib.getExe pkgs.topiary} $out/bin/topiary-yuck \
                --set TOPIARY_CONFIG_FILE "$out/share/${languagesConfigName}" \
                --set TOPIARY_LANGUAGE_DIR "$out/share/languages"

              cp -r $src/languages $out/share/languages
              cp ${languagesConfigFile} $out/share/${languagesConfigName}
            '';

          meta = {
            description = "Simple shell script wrapper around topiary to format yuck files more easily";
            homepage = "https://github.com/dod-101/topiary-yuck";
            license = lib.licenses.mit;
          };
        });
      in
      rec {
        packages = {
          default = package {};
          withBuiltGrammars = package { withBuiltGrammars = true; };
        };

        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [
            topiary
            graphviz
            packages.default
          ];
        };
      }
    );
}
