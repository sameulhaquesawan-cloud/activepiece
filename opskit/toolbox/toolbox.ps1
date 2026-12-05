$Cmd = $args
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path "$PSScriptRoot\..\..").Path
$image = 'opskit-toolbox:local'

function Invoke-Git {
  $out = git -C $repo @args
  if ($LASTEXITCODE -ne 0) { throw "git $($args -join ' ') failed (exit $LASTEXITCODE)" }
  $out
}

if (-not (docker images -q $image)) {
  docker build -t $image $PSScriptRoot
  if ($LASTEXITCODE -ne 0) { throw "docker build of $image failed" }
}

$tmpIndex = Join-Path $env:TEMP "opskit-toolbox-index-$PID"
Copy-Item (Join-Path $repo '.git\index') $tmpIndex -Force
$env:GIT_INDEX_FILE = $tmpIndex
try {
  Invoke-Git add -A | Out-Null
  $tree = Invoke-Git write-tree
  $commit = Invoke-Git commit-tree $tree -p HEAD -m 'toolbox snapshot'
  Invoke-Git update-ref refs/toolbox/wip $commit | Out-Null
} finally {
  Remove-Item Env:\GIT_INDEX_FILE
  Remove-Item $tmpIndex -Force -ErrorAction SilentlyContinue
}

docker run --rm -e "TOOLBOX_REF=$commit" -v //var/run/docker.sock:/var/run/docker.sock -v /opskit-work:/opskit-work -v "${repo}:/repo:ro" $image @Cmd
$code = $LASTEXITCODE
git -C $repo update-ref -d refs/toolbox/wip
exit $code
