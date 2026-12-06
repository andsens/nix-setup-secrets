{
  description = "Nix setup-secrets";
  inputs = {
    systems.url = "github:nix-systems/default-linux";
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    flake-parts.url = "github:hercules-ci/flake-parts";
    docs = {
      url = "github:andsens/nix-docs";
      inputs.systems.follows = "systems";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };
  };
  outputs =
    {
      systems,
      flake-parts,
      nixpkgs,
      ...
    }@inputs:
    flake-parts.lib.mkFlake { inherit inputs; } (
      {
        flake-parts-lib,
        inputs,
        self,
        ...
      }:
      let
        inherit (flake-parts-lib) importApply;
      in
      {
        systems = import systems;
        flake.nixosModules.default = importApply ./nix/modules/default {
          inherit self inputs;
        };
        perSystem =
          { pkgs, lib, ... }:
          let
            options-docs = inputs.docs.lib.docs.options {
              inherit pkgs;
              modules = lib.attrValues self.nixosModules;
              repoPath = toString self;
              repoLinkPrefix = "https://github.com/andsens/nixos-setup-secrets/blob/main";
            };
          in
          {
            apps.update-docs.program = inputs.docs.lib.utils.updateRepo {
              inherit pkgs;
              paths."docs/options.md" = options-docs;
            };
            checks.units = import ./nix/tests/units.nix { inherit self pkgs; };
            checks.testing = import ./nix/tests/testing.nix { inherit self pkgs; };
            packages = {
              nixos-setup-secrets = pkgs.callPackage ./nix/modules/default/package.nix { };
              options-docs = options-docs;
            };
          };
      }
    );
}
