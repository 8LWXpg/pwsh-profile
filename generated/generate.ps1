# generate completion script instead of calling executable directly to reduce startup time

Push-Location $PSScriptRoot

zoxide init powershell > zoxide.ps1
starship init powershell > starship.ps1
komac complete powershell > komac.ps1
fj completion power-shell > fj.ps1

Pop-Location
