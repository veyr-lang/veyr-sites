{
  description = "Veyr website and docs monorepo tooling";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
  };

  outputs =
    inputs@{
      flake-parts,
      nixpkgs,
      ...
    }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];

      perSystem =
        { system, ... }:
        let
          pkgs = import nixpkgs {
            inherit system;

            config = {
              android_sdk.accept_license = true;
            };
          };

          inherit (pkgs) lib stdenv;

          nodejs = pkgs.nodejs_24;
          nixfmt = pkgs.nixfmt;

          nixFormatter = pkgs.writeShellApplication {
            name = "nixfmt";
            runtimeInputs = [
              pkgs.fd
              nixfmt
            ];
            text = ''
              if [ "$#" -eq 0 ]; then
                exec fd --extension nix --exec nixfmt {}
              fi

              exec nixfmt "$@"
            '';
          };

          nubVersion = "0.2.8";
          nubSources = {
            x86_64-linux = {
              url = "https://registry.npmjs.org/@nubjs/nub-linux-x64/-/nub-linux-x64-${nubVersion}.tgz";
              hash = "sha512-agNfin9Lzu10HRC1IPitT1dJ0tH8HECtRvetBFDvnPzjOwP/41uU84Z2RXWVVCYTtDcQyJKwuAeD1LHRptgLaw==";
            };
            aarch64-linux = {
              url = "https://registry.npmjs.org/@nubjs/nub-linux-arm64/-/nub-linux-arm64-${nubVersion}.tgz";
              hash = "sha512-BkHOmMKQ88iiHV+LV0RDV2b0Kfgg6S03TrhQxeY5wapPiCKDdIvbQlHPqWTQXKgX1ah+HoXdDpPahaTjupOprA==";
            };
            x86_64-darwin = {
              url = "https://registry.npmjs.org/@nubjs/nub-darwin-x64/-/nub-darwin-x64-${nubVersion}.tgz";
              hash = "sha512-a54TJESqe4o9+eCuK9TGPWEnlPFVr3bcbYrdflafQ/yczaT0zIeRksSA5sHUiLTQ/RsHjhfUa/YHh6bR4diYcw==";
            };
            aarch64-darwin = {
              url = "https://registry.npmjs.org/@nubjs/nub-darwin-arm64/-/nub-darwin-arm64-${nubVersion}.tgz";
              hash = "sha512-HQA8VJTTx8W6AgWk0Mc+DWj0hi2qvMgvJYB+/Zh6jn99z62dP7HwZ7LrDYpLayVcRiVk/xrmzY9G0+93CqK/fw==";
            };
          };

          nub = stdenv.mkDerivation {
            pname = "nub";
            version = nubVersion;

            src = pkgs.fetchurl nubSources.${system};

            nativeBuildInputs = lib.optionals stdenv.isLinux [
              pkgs.autoPatchelfHook
            ];
            buildInputs = lib.optionals stdenv.isLinux [
              stdenv.cc.cc.lib
              pkgs.glibc
            ];

            dontConfigure = true;
            dontBuild = true;

            installPhase = ''
              runHook preInstall

              mkdir -p $out
              cp -R bin $out/
              chmod +x $out/bin/nub $out/bin/nubx

              runHook postInstall
            '';

            meta = {
              description = "All-in-one Rust toolkit for Node.js projects";
              homepage = "https://nubjs.com/docs";
              license = lib.licenses.mit;
              mainProgram = "nub";
              platforms = builtins.attrNames nubSources;
            };
          };

          # nixpkgs does not currently package Vercel CLI. Keep the command in
          # PATH and let Nub fetch/run the npm CLI the same way CI will.
          vercel = pkgs.writeShellApplication {
            name = "vercel";
            runtimeInputs = [ nub ];
            text = ''
              exec nubx vercel "$@"
            '';
          };

          # Runtime and package manager used by every app in the monorepo.
          nodeRuntime = [
            nodejs
            nub
          ];

          # General CLI support for fetching packages and working with Vercel.
          siteTooling = [
            pkgs.git
            pkgs.cacert
          ];

          # Language servers Helix can discover from PATH.
          languageServers = [
            # TypeScript / TSX. Helix's default TypeScript config uses this LSP.
            pkgs.typescript
            pkgs.typescript-go
            pkgs.typescript-language-server

            # Astro, CSS, HTML, JSON, Tailwind, Markdown, YAML, TOML, and Nix.
            pkgs.astro-language-server
            pkgs.vscode-langservers-extracted
            pkgs.tailwindcss-language-server
            pkgs.marksman
            pkgs.yaml-language-server
            pkgs.taplo
            pkgs.nixd
            pkgs.nil
          ];

          # Formatters for app sources and repository config.
          formatters = [
            pkgs.prettier
            nixfmt
            pkgs.taplo
          ];

          # Fast lint/static-analysis tools for JS/TS and Nix.
          linters = [
            pkgs.oxlint
            pkgs.statix
            pkgs.deadnix
          ];

          # Deployment tools. Vercel is routed through Nub because nixpkgs does
          # not currently package the Vercel CLI.
          deployTooling = [
            vercel
          ];

          # Local editor binary so health checks run against the same toolchain.
          editorTooling = [
            pkgs.helix
          ];
        in
        {
          packages = {
            inherit nub vercel;
            default = nub;
          };

          devShells.default = pkgs.mkShell {
            packages =
              nodeRuntime
              ++ siteTooling
              ++ languageServers
              ++ formatters
              ++ linters
              ++ deployTooling
              ++ editorTooling;

            env = {
              NPM_CONFIG_AUDIT = "false";
              NPM_CONFIG_FUND = "false";
              VERCEL_TELEMETRY_DISABLED = "1";
            };

            shellHook = ''
              export PATH="$PWD/node_modules/.bin:$PATH"
            '';
          };

          formatter = nixFormatter;
        };
    };
}
