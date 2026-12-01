Set-StrictMode -Version Latest

# sudo
function sudo {
	begin {
		function toBase64String([string]$cmdLine) {
			[Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($cmdLine))
		}
	}
	end {
		switch ($args[0]) {
			$null {
				sudo.exe pwsh -nol
				break
			}
			'!!' {
				$encoded = toBase64String "$(Get-History -c 1)"
				sudo.exe pwsh -e $encoded
				break
			}
			{ $_ -is [scriptblock] } {
				$sb = $_
				$sbArgs = $args.Count -eq 1 ? @() : $args[1..($args.Count - 1)]

				$argLiteral = $sbArgs | ForEach-Object {
					if ($_ -is [string]) {
						"'$($_ -replace "'", "''"  )'"
					} else {
						$_
					}
				}

				$encoded = toBase64String "& { $sb } $($argLiteral -join ' ')"
				sudo.exe pwsh -e $encoded
				break
			}
			{ Get-Command $_ -Type Application -ErrorAction Ignore } {
				# pass as-is for native command
				sudo.exe $args
				break
			}
			{ Get-Command $_ -Type Cmdlet, ExternalScript, Alias -ErrorAction Ignore } {
				$encoded = toBase64String "$args"
				sudo.exe pwsh -e $encoded
				break
			}
			default {
				throw "Cannot find '$_'"
			}
		}
	}
}

Set-Alias edit E:\rs\edit\target\release\edit.exe

# prevent loading profile in scripts
$temp = ([System.Environment]::GetCommandLineArgs())
if ($temp.Count -gt 1 -and
	$temp -notcontains '-NoExit' -and
	$temp -notcontains '-NoLogo' -and
	$temp -notcontains '-noe' -and
	$temp -notcontains '-nol') {
	return
}
Remove-Variable temp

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

Import-Module PSFzf
$env:FZF_DEFAULT_OPTS = '--height=50% --layout=reverse'

if ($Host.UI.RawUI.WindowSize.Height -lt 15 -or $Host.UI.RawUI.WindowSize.Width -lt 54) {
	Set-PSReadLineOption -PredictionViewStyle InlineView
} else {
	Set-PSReadLineOption -PredictionViewStyle ListView
}
Set-PSReadLineOption -BellStyle Visual
Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r' -EnableAliasFuzzySetLocation

Set-PSReadLineKeyHandler -Chord Ctrl+d -Function DeleteCharOrExit
Set-PSReadLineKeyHandler -Key Tab -Function Complete

$ProfileFolder = 'E:\ps1\profile'
. "$ProfileFolder\keys.ps1"
. "$ProfileFolder\scripts.ps1"
. "$ProfileFolder\complete.ps1"
Get-ChildItem $ProfileFolder\generated -Exclude generate.ps1, gh.ps1 | ForEach-Object { & $_.FullName }
Remove-Variable ProfileFolder

$env:UV_PYTHON = '3.13'
