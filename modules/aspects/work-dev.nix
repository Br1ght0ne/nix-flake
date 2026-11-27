{ den, ... }:
{
  den.aspects.work-dev = {
    includes = [
      (den.batteries.unfree [
        "chatgpt"
        "linear"
        "orbstack"
        "slack"
      ])
    ];

    darwin.homebrew.casks = [ "granola" ];

    homeManager = { pkgs, self', ... }: {
      home.packages = with pkgs; [
        rustc
        cargo
        nodejs
        bun
        (google-cloud-sdk.withExtraComponents [ google-cloud-sdk.components.gke-gcloud-auth-plugin ])
        linear
        orbstack
        chatgpt
        slack
        self'.packages.gather-v2
      ];
    };
  };
}
