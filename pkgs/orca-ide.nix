# Not in nixpkgs (pkgs.orca is the GNOME screen reader); wraps the upstream AppImage.
{
  lib,
  appimageTools,
  fetchurl,
}:

let
  pname = "orca-ide";
  version = "1.4.312";
  src = fetchurl {
    url = "https://github.com/stablyai/orca/releases/download/v${version}/orca-linux.AppImage";
    hash = "sha256-bd8Kek4vABIxAzkuFyAneirtkv6Uyv46y4261aSej3I=";
  };
  contents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  extraInstallCommands = ''
    install -Dm444 ${contents}/orca-ide.desktop $out/share/applications/orca-ide.desktop
    substituteInPlace $out/share/applications/orca-ide.desktop --replace-fail 'Exec=AppRun' 'Exec=orca-ide'
    cp -r ${contents}/usr/share/icons $out/share/
  '';

  meta = {
    description = "IDE for running coding agents in parallel git worktrees";
    homepage = "https://github.com/stablyai/orca";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "orca-ide";
  };
}
