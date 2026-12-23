{
  description = "CLI wrappers for sqshq/sampler components";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";
  };

  outputs = { self, nixpkgs }:
    let
      forAllSystems = nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ];
      components = [
        "runchart"
        "sparkline"
        "barchart"
        "gauge"
        "textbox"
        "asciibox"
      ];
    in
    {
      packages = forAllSystems (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          mkMetric = component: pkgs.writeShellApplication {
            name = component;
            runtimeInputs = with pkgs; [
              sampler
              jq
              coreutils
            ];
            text = ''
              exec ${pkgs.bash}/bin/bash ${./metrics.sh} ${component} "$@"
            '';
          };
        in
        (nixpkgs.lib.genAttrs components mkMetric) // {
          default = self.packages.${system}.sparkline;
        });
    };
}
