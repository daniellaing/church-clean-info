{
  description = "Document containing information about Bon Accord Free Church cleaning.";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    nixpkgs,
    flake-parts,
    self,
    ...
  } @ inputs:
    flake-parts.lib.mkFlake {inherit inputs;} {
      systems = nixpkgs.lib.systems.flakeExposed;
      imports = [inputs.git-hooks.flakeModule];

      perSystem = {
        config,
        pkgs,
        ...
      }: let
        tex = (pkgs.texliveSmall.withPackages (ps:
          with ps; [
            scheme-minimal
            latex-bin
            latexmk
            # --- Dependencies
            datetime
            fancyhdr
            geometry
            graphics
            hyperref
            kpfonts
            nth
            # --- Transative dependencies
            amsmath # nth
            epstopdf-pkg # graphics
            fmtcount # datetime
            fontspec # kpfonts
            kpfonts-otf # kpfonts
            lualatex-math # nth
            realscripts # kpfonts
            unicode-math # nth
            xkeyval # datetime
          ])).overrideAttrs {withDocs = true;};

        document = pkgs.callPackage ({
          stdenvNoCC,
          writableTmpDirAsHomeHook,
          version ? self.shortRev or "dirty",
        }:
          stdenvNoCC.mkDerivation rec {
            inherit version;
            pname = "ba-church-clean-info";
            src = self;

            SOURCE_DATE_EPOCH = "${toString self.lastModified}";

            buildInputs = [
              tex
              writableTmpDirAsHomeHook
            ];

            preBuild = ''
              substituteInPlace main.tex --replace-fail "\version{}" "\version{${version}}";
            '';

            installPhase = ''
              mkdir -p $out
              cp main.pdf $out/Cleaning\ Info.pdf
            '';
          }) {};
      in {
        packages = {
          inherit document;
          default = document;
        };

        pre-commit = {
          check.enable = false;
          settings.hooks = {
            actionlint.enable = true;
            typos.enable = true;
          };
        };

        devShells.default = pkgs.mkShell {
          SOURCE_DATE_EPOCH = toString self.lastModified;
          packages = [tex];

          shellHook = config.pre-commit.installationScript;
        };
      };
    };
}
