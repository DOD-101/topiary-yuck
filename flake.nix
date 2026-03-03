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

          installPhase = ''
            mkdir -p $out/bin
            cp ./topiary-yuck.sh $out/bin/topiary-yuck
            chmod +x $out/bin/topiary-yuck
            wrapProgram $out/bin/topiary-yuck \
              --prefix PATH : ${lib.makeBinPath [ pkgs.topiary ]}

            cp -r ./languages $out/bin/languages
          ''
          + lib.optionalString withBuiltGrammars "cp ${languagesConfig} $out/bin/languages.json"
          + lib.optionalString (!withBuiltGrammars) "cp ./languages.ncl $out/bin/languages.ncl";
          fixupPhase = lib.optionalString withBuiltGrammars ''
            sed -i "s/languages.ncl/languages.json/" $out/bin/.topiary-yuck-wrapped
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
