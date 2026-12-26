param([string]$Factorio = 'C:\Program Files (x86)\Steam\steamapps\common\Factorio\bin\x64\factorio.exe')
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot
$work=Join-Path ([IO.Path]::GetTempPath()) ("rnm-"+[guid]::NewGuid())
$mods=Join-Path $work 'mods'
$name='RoboportNetworkManager_1.0.1'
Expand-Archive "$root/$name.zip" $mods
$mod=Join-Path $mods $name
$keys=@()
foreach($lang in 'en','de','es-ES','fr','ja','pl','pt-BR','ru','uk','zh-CN'){
  $current=foreach($line in Get-Content "$mod/locale/$lang/groups.cfg" -Encoding UTF8){
    if($line.StartsWith('[')){$section=$line}
    elseif($line){
      $key,$value=$line -split '=',2
      if(!$value){throw "Missing translation $lang $key"}
      $tokens=[regex]::Matches($value,'__\d+__|\[item=roboport\]').Value | Sort-Object
      "$section$key $tokens"
    }
  }
  if($lang -eq 'en'){$keys=$current}
  if($current.Count -ne 33 -or (Compare-Object $keys $current)){throw "Locale error $lang"}
}
Set-Content "$work/config.ini" "[path]`nread-data=__PATH__system-read-data__`nwrite-data=$work"
Get-Content "$PSScriptRoot/check.lua" | Add-Content "$mod/control.lua"
& $Factorio --config "$work/config.ini" --mod-directory $mods --create "$work/test.zip" | Out-Host
if($LASTEXITCODE -ne 0 -or !(Select-String "$work/factorio-current.log" -Pattern 'GROUPS AND COVERAGE PASSED')){throw "Test failed. See $work"}
Write-Output "Passed. Test map and logs in $work"
