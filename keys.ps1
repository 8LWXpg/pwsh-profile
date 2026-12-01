using namespace System.Management.Automation
using namespace System.Management.Automation.Language
using namespace Microsoft.PowerShell

Set-PSReadLineKeyHandler -Chord '"', "'" `
	-BriefDescription SmartInsertQuote `
	-Description 'Insert paired quotes if not already in a quote' `
	-ScriptBlock {
	param([System.ConsoleKeyInfo]$key, $arg)

	$quote = $key.KeyChar

	$selectionStart, $selectionLength = $null, $null
	[PSConsoleReadLine]::GetSelectionState([ref]$selectionStart, [ref]$selectionLength)

	$line, $cursor = $null, $null
	[PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)

	# If text is selected, just quote it without any smarts
	if ($selectionStart -ne -1) {
		[PSConsoleReadLine]::Replace($selectionStart, $selectionLength, $quote + $line.SubString($selectionStart, $selectionLength) + $quote)
		[PSConsoleReadLine]::SetCursorPosition($cursor + 1)
		return
	}

	[Ast]$ast, [Token[]]$tokens, [ParseError[]]$parseErrors = $null, $null, $null
	[PSConsoleReadLine]::GetBufferState([ref]$ast, [ref]$tokens, [ref]$parseErrors, [ref]$null)

	function FindToken {
		param([Token[]]$tokens, $cursor)

		foreach ($token in $tokens) {
			if ($cursor -lt $token.Extent.StartOffset) { continue }
			if ($cursor -lt $token.Extent.EndOffset) {
				$result = $token
				$token = $token -as [StringExpandableToken]
				if ($token) {
					$nested = FindToken $token.NestedTokens $cursor
					if ($nested) { $result = $nested }
				}

				return $result
			}
		}
		return $null
	}

	$token = FindToken $tokens $cursor

	# Cursor is on the closing quote of a string: step over it
	if ($token -and $cursor -lt $line.Length -and
		$line[$cursor] -ceq $quote -and
		$token.Extent.EndOffset -eq ($cursor + 1) -and
		-not ($cursor -gt 0 -and $line[$cursor - 1] -eq '`')) {
		[PSConsoleReadLine]::SetCursorPosition($cursor + 1)
		return
	}

	if ($token) {
		if ($line.Substring(0, $cursor).Split($quote).Count - 1 -band 1) {
			# Odd number of quotes before the cursor, insert a single quote
			[PSConsoleReadLine]::Insert($quote)
		} else {
			# Insert matching quotes, move cursor to be in between the quotes
			[PSConsoleReadLine]::Insert("$quote$quote")
			[PSConsoleReadLine]::SetCursorPosition($cursor + 1)
		}
		return
	}

	[PSConsoleReadLine]::Insert($quote)
}

Set-PSReadLineKeyHandler -Chord '(', '{', '[' `
	-BriefDescription InsertPairedBraces `
	-Description 'Insert matching braces' `
	-ScriptBlock {
	param($key, $arg)

	[char]$closeChar = switch ($key.KeyChar) {
		'(' { ')' }
		'{' { '}' }
		'[' { ']' }
	}

	$selectionStart, $selectionLength = $null, $null
	[PSConsoleReadLine]::GetSelectionState([ref]$selectionStart, [ref]$selectionLength)

	$line, $cursor = $null, $null
	[PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)

	if ($selectionStart -ne -1) {
		# Text is selected, wrap it in brackets
		[PSConsoleReadLine]::Replace($selectionStart, $selectionLength, $key.KeyChar + $line.SubString($selectionStart, $selectionLength) + $closeChar)
		[PSConsoleReadLine]::SetCursorPosition($cursor + 1)
	} else {
		# No text is selected, insert a pair
		[PSConsoleReadLine]::Insert("$($key.KeyChar)$closeChar")
		[PSConsoleReadLine]::SetCursorPosition($cursor + 1)
	}
}

Set-PSReadLineKeyHandler -Chord ')', ']', '}' `
	-BriefDescription SmartClosingBrace `
	-Description 'Insert matching brace or move cursor past existing one' `
	-ScriptBlock {
	param($key, $arg)

	$line, $cursor = $null, $null
	[PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)

	if ($cursor -lt $line.Length -and $line[$cursor] -eq $key.KeyChar) {
		[PSConsoleReadLine]::SetCursorPosition($cursor + 1)
	} else {
		[PSConsoleReadLine]::Insert($key.KeyChar)
	}
}

Set-PSReadLineKeyHandler -Chord 'BackSpace' `
	-BriefDescription DeletePair `
	-Description 'Delete matching brace or quote' `
	-ScriptBlock {
	param($key, $arg)

	$line, $cursor = $null, $null
	[PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)

	if ($cursor -lt $line.Length -and
		$cursor -gt 1 -and
		$line.Substring($cursor - 1, 2) -in "''", '""', '()', '[]', '{}') {
		[PSConsoleReadLine]::Delete($cursor - 1, 2)
	} else {
		[PSConsoleReadLine]::BackwardDeleteChar()
	}
}

Set-PSReadLineKeyHandler -Chord 'Ctrl+e' `
	-BriefDescription EncloseLine `
	-Description 'Enclose line with parentheses' `
	-ScriptBlock {
	param($key, $arg)

	$line, $cursor = $null, $null
	[PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)
	[PSConsoleReadLine]::Replace(0, $line.Length, "($($line))")
}
