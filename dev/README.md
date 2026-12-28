# Development environments

```
templates/   standalone devenv starters: go, node, java, python, python-ai, rust
company/     personal environments for company projects; their repos stay free of Nix files
```

## New project

```bash
mkdir ~/my-app && cd ~/my-app
cp -r ~/kiln-nix/dev/templates/go/. .
direnv allow
```

`python-ai` is for SDKs that need Python 3.12 and prebuilt wheels such as `opencv-python`. Those load `libstdc++`, `libGL` and glib at run time, which a Nix Python does not find, so the template sets `LD_LIBRARY_PATH`. Install into the project's venv with `uv pip install`; the Nix Python has no `pip`.

## Company project

Do not add `devenv.nix`, `.envrc` or `.devenv` to a company repository until the company agrees. Keep the environment here and point an untracked `.envrc` at it:

```bash
mkdir ~/kiln-nix/dev/company/project-a
cd ~/kiln-nix/dev/company/project-a
cp ../../templates/go/{devenv.yaml,.envrc} .
cp ../project-a.nix.example devenv.nix      # imports a template; add services and pins here

cd ~/work/project-a
echo 'source_env ~/kiln-nix/dev/company/project-a' > .envrc
echo .envrc >> .git/info/exclude            # ignored on this machine only
direnv allow ~/kiln-nix/dev/company/project-a && direnv allow
```

This repository is public: never commit company secrets, `.env` files or internal details here.
