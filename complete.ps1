#region winget
Register-ArgumentCompleter -Native -CommandName winget -ScriptBlock {
	param($wordToComplete, $commandAst, $cursorPosition)
	winget complete --word "$wordToComplete" --commandline "$commandAst" --position $cursorPosition | ForEach-Object {
		[System.Management.Automation.CompletionResult]::new($_)
	}
}
#endregion

#region dotnet
Register-ArgumentCompleter -Native -CommandName dotnet -ScriptBlock {
	param($wordToComplete, $commandAst, $cursorPosition)
	dotnet complete --position $cursorPosition "$commandAst" | ForEach-Object {
		[System.Management.Automation.CompletionResult]::new($_)
	}
}
#endregion

#region sudo
Register-ArgumentCompleter -Native -CommandName sudo -ScriptBlock {
	param($wordToComplete, $commandAst, $cursorPosition)

	$text = $commandAst.Extent.Text
	$cursor = $cursorPosition

	$text = $text.TrimStart('sudo ')
	$cursor = $cursor - ('sudo ').Length
	if ($cursor -lt 0 -or $text.StartsWith('!!')) {
		return
	}

	(TabExpansion2 -inputScript $text -cursorColumn $cursor).CompletionMatches
}
#endregion

$env:CARAPACE_EXCLUDES = 'vi,vim,nvim,typst,zoxide,starship'
$env:CARAPACE_NOSPACE = '*'
$env:CARAPACE_TOOLTIP = 1
Set-PSReadLineOption -Colors @{ 'Selection' = "`e[7m" }
(carapace _carapace) -join "`n" | Invoke-Expression

Import-Module '~\scoop\modules\scoop-completion'

Set-Alias lg lazygit.exe
