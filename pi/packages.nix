# Third-party pi extensions. Lockfiles are not used because their `resolved` entries lack integrity hashes.
{ pkgs }:
let
  plain =
    {
      pname,
      version,
      src,
      patches ? [ ],
    }:
    pkgs.stdenvNoCC.mkDerivation {
      inherit
        pname
        version
        src
        patches
        ;
      installPhase = ''
        runHook preInstall
        mkdir -p $out
        cp -r . $out/
        runHook postInstall
      '';
      meta.description = "pi extension: ${pname}";
    };

  nodeModules =
    {
      pname,
      version,
      src,
      hash,
      npmFlags ? [ ],
    }:
    pkgs.stdenvNoCC.mkDerivation {
      pname = "${pname}-node-modules";
      inherit version src;

      nativeBuildInputs = [ pkgs.nodejs ];
      NIX_SSL_CERT_FILE = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";

      outputHashMode = "recursive";
      outputHashAlgo = "sha256";
      outputHash = hash;

      dontFixup = true;

      buildPhase = ''
        runHook preBuild
        export HOME="$TMPDIR"
        npm ci --ignore-scripts --no-audit --no-fund --loglevel=error \
          ${pkgs.lib.escapeShellArgs npmFlags}
        runHook postBuild
      '';

      installPhase = ''
        runHook preInstall
        mkdir -p $out
        cp -r node_modules $out/node_modules
        runHook postInstall
      '';
    };

  withDeps =
    {
      pname,
      version,
      src,
      npmHash,
      npmFlags ? [ ],
      subdir ? ".",
    }:
    pkgs.runCommand "${pname}-${version}"
      {
        meta.description = "pi extension: ${pname}";
        passthru.extensionPath = subdir;
      }
      ''
        mkdir -p $out
        cp -r ${src}/. $out/
        chmod -R u+w $out
        rm -rf $out/node_modules
        cp -r ${
          nodeModules {
            inherit
              pname
              version
              src
              npmFlags
              ;
            hash = npmHash;
          }
        }/node_modules $out/node_modules
      '';
  rpivExtension =
    {
      pname,
      npmHash,
      subdir,
    }:
    withDeps {
      inherit pname npmHash subdir;
      version = "2.16.0";
      src = pkgs.fetchFromGitHub {
        owner = "juicesharp";
        repo = "rpiv-mono";
        tag = "v2.16.0";
        hash = "sha256-HZOZ+OJXu+Czzt7Fypns9MXp4Lbkn5ae3WpXGnLkyGY=";
      };
      npmFlags = [
        "--omit=dev"
        "--legacy-peer-deps"
        "--include-workspace-root=false"
        "--workspace=@juicesharp/${pname}"
      ];
    };
in
{
  rpiv-ask-user-question = rpivExtension {
    pname = "rpiv-ask-user-question";
    npmHash = "sha256-0XCSD1oNZpFBIXBy6w3HLpkZDnIs4HoKwSpwT/OxTkA=";
    subdir = "packages/rpiv-ask-user-question";
  };

  rpiv-todo = rpivExtension {
    pname = "rpiv-todo";
    npmHash = "sha256-+RH2EgqdyDUIJP9fah3/YoDCPHIBAvY7YFkVeVXyjgQ=";
    subdir = "packages/rpiv-todo";
  };

  pi-btw = plain {
    pname = "pi-btw";
    version = "0.10.1";
    src = pkgs.fetchFromGitHub {
      owner = "dbachelder";
      repo = "pi-btw";
      tag = "v0.10.1";
      hash = "sha256-ghxaDGfvbVBYhnYZXfrQCNE4hLIdmjugUqzR6GlTNdY=";
    };
  };

  zentui = plain {
    pname = "pi-zentui";
    version = "0.35.0";
    src = pkgs.fetchFromGitHub {
      owner = "lmilojevicc";
      repo = "pi-zentui";
      tag = "v0.35.0";
      hash = "sha256-FJvMyXYQKIG3vFz0xuzBJN3ryQcjTG0l9/cWq3Pvp8k=";
    };
  };

  pi-subagents = withDeps {
    pname = "pi-subagents";
    version = "0.90.0";
    src = pkgs.fetchFromGitHub {
      owner = "nicobailon";
      repo = "pi-subagents";
      tag = "v0.90.0";
      hash = "sha256-I8vK89gZ2o6nTL3N0vvE2/BHJVGJMS4m/VspBlsGYvE=";
    };
    npmHash = "sha256-7ETX9ALUPfTfwaydrMBRKw9DIg6AyoqaXvFZvLg7BHg=";
    npmFlags = [
      "--omit=dev"
    ];
  };

  pi-web-access = withDeps {
    pname = "pi-web-access";
    version = "0.49.0";
    src = pkgs.fetchFromGitHub {
      owner = "nicobailon";
      repo = "pi-web-access";
      tag = "v0.49.0";
      hash = "sha256-9ObBLnQFzfvq/3s27RGeW+VXwaK5x5Sz9wI8ihLWpRw=";
    };
    npmHash = "sha256-+Iew6/Y/qDr7h67JxVsiuS5lyLxQlpb5PfhFdvE7LMY=";
    npmFlags = [
      "--omit=dev"
    ];
  };

  pi-guard = withDeps {
    pname = "pi-guard";
    version = "1.6.0";
    src = pkgs.fetchFromGitHub {
      owner = "jdiamond";
      repo = "pi-guard";
      tag = "v1.6.0";
      hash = "sha256-il/wRNdV2zLi07b6SBubuJX4R+HXIiV0Bsx0XrWSckE=";
    };
    npmHash = "sha256-nwer1uc8wiOV5v1IPbxN5gMRTP++ihffuFlSjcZb7cU=";
    npmFlags = [
      "--omit=dev"
    ];
  };

  mcp-adapter = withDeps {
    pname = "pi-mcp-adapter";
    version = "7.0.1";
    src = pkgs.fetchFromGitHub {
      owner = "nicobailon";
      repo = "pi-mcp-adapter";
      tag = "v7.0.1";
      hash = "sha256-OyHd9Se7HDjbu8K668Q8/Z+sq83apfqHoKn72N8PBqg=";
    };
    npmHash = "sha256-lVLycrcyVm2+rVrsBFKIackiAdScqweNGxyOdCorgKg=";
    npmFlags = [
      "--omit=dev"
    ];
  };
}
