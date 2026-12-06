{
  description = "mochi-shell: a soft, bouncy Material 3 desktop shell for Hyprland, Niri and Sway, built on Quickshell";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    quickshell = {
      url = "git+https://git.outfoxxed.me/outfoxxed/quickshell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { self, nixpkgs, quickshell }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system} system);
    in
    {
      packages = forAllSystems (
        pkgs: system: {
          mochi-shell = pkgs.callPackage ./nix/package.nix {
            quickshell = quickshell.packages.${system}.default;
          };
          default = self.packages.${system}.mochi-shell;
        }
      );

      homeManagerModules.default = import ./nix/hm-module.nix self;
      homeManagerModules.mochi-shell = self.homeManagerModules.default;

      # the login screen (greetd): programs.mochi-shell.greeter.enable
      nixosModules.greeter = import ./nix/greeter-module.nix self;

      devShells = forAllSystems (
        pkgs: system: {
          default = pkgs.mkShell {
            packages = [
              quickshell.packages.${system}.default
              pkgs.matugen
              pkgs.kdePackages.qtdeclarative # qmllint / qmlls
              pkgs.grim # scripts/dev/shot
              pkgs.python3 # scripts/dev/cfgset, the helpers
            ];
            shellHook = ''
              echo "mochi-shell dev: run 'qs -p ./shell' (hot reloads on save), or scripts/dev/run"
              echo "notes for people and AI assistants: AGENTS.md"
            '';
          };
        }
      );

      formatter = forAllSystems (pkgs: _: pkgs.nixfmt-rfc-style);
    };
}
