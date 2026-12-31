#!/usr/bin/env bash
# Checks everything without a Google account and without creating anything.
# Only Docker is needed. The plan runs with no network and a fake credential, on a copy of the project.
set -euo pipefail
export MSYS_NO_PATHCONV=1
cd "$(dirname "$0")/.."
src=$(pwd -W 2>/dev/null || pwd) # on Windows, the real path, which Docker understands
image=hashicorp/terraform:1.17.3
work=terraform-check-$$ cache=terraform-check-cache
trap 'docker volume rm $work >/dev/null' EXIT
docker volume create $work >/dev/null; docker volume create $cache >/dev/null

docker run --rm -v "$src:/src:ro" -v $work:/work -v $cache:/cache -e TF_PLUGIN_CACHE_DIR=/cache -e TF_CLI_ARGS_validate=-no-color -e TF_CLI_ARGS_test=-no-color --entrypoint sh $image -ec '
  cd /src && tar -c --exclude=.git --exclude=.terraform --exclude="*.tfvars" --exclude="*.tfstate*" . | tar -x -C /work; cd /work
  echo "== format"; terraform fmt -check -recursive && echo ok
  for dir in bootstrap environments/dev environments/prod modules/*; do
    echo "== $dir"
    case $dir in modules/*) lock= ;; *) lock=-lockfile=readonly ;; esac
    terraform -chdir=$dir init -backend=false $lock -input=false >/tmp/init 2>&1 || { cat /tmp/init; exit 1; }
    terraform -chdir=$dir validate
    [ ! -d $dir/tests ] || terraform -chdir=$dir test
  done
  # The plan needs a backend: a local one, only in this copy
  for env in dev prod; do
    printf "terraform {\n  backend \"local\" {}\n}\n" > environments/$env/backend_override.tf
    terraform -chdir=environments/$env init -reconfigure -input=false >/dev/null
  done'

docker run --rm --network none -v $work:/work -v $cache:/cache -e GOOGLE_OAUTH_ACCESS_TOKEN=fake --entrypoint sh $image -ec '
  cd /work
  for dir in bootstrap environments/dev environments/prod; do
    echo "== plan of $dir, with no network"
    vars=; [ ! -f $dir/terraform.tfvars.example ] || vars=-var-file=terraform.tfvars.example
    terraform -chdir=$dir plan -input=false -no-color -var project_id=example-project $vars > /tmp/plan 2>&1 || { cat /tmp/plan; exit 1; }
    grep -E "^  # |^Plan:" /tmp/plan
  done'
echo "ALL PASSED: nothing was created"
