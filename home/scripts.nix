{ pkgs, ... }:
let
  script =
    name: runtimeInputs: extraText:
    pkgs.writeShellApplication {
      inherit name runtimeInputs;
      text = extraText + builtins.readFile ./scripts/${name}.sh;
    };

  vpnCommon = builtins.readFile ./scripts/vpn-common.sh;
in
{
  # systemctl and nmcli come from the system PATH so sudo matches the NOPASSWD rules in modules/vpn.nix.
  home.packages = with pkgs; [
    (script "figma-session-import" [
      python3
      openssl
      libsecret
      procps
      coreutils
    ] "")
    (script "get-sts" [
      awscli2
      jq
      libnotify
    ] "")
    # Claude <-> pi peer orchestration over herdr (see docs/decisions/claude-pi-orchestration.md).
    # herdr comes from the user profile, like systemctl above.
    (script "orch" [
      python3
      coreutils
      findutils
      gnused
    ] "")
    (script "layout-cycle" [
      umbriel
      noctalia
      gnused
    ] "")
    (script "vpn-toggle" [
      jq
      noctalia
      libnotify
      procps
    ] vpnCommon)
    (script "vpn-status" [ jq ] vpnCommon)
    (script "sec" [
      sops
      jq
      gnugrep
    ] "")
  ];
}
