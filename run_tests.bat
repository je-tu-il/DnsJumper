@echo off
chcp 65001 >nul
cd /d "%~dp0"
powershell -NoProfile -Command "$c=[IO.File]::ReadAllText('dns_jumper.bat',[Text.Encoding]::UTF8); $m='<# ::POWERSHELL_PAYLOAD:: #>'; $p=$c.Substring($c.LastIndexOf($m)+$m.Length); $err=$null; [Management.Automation.Language.Parser]::ParseInput($p,[ref]$null,[ref]$err)|Out-Null; if($err){$err; exit 1}; Write-Host '[OK] Syntax PowerShell DnsJumper valide.'"
exit /b %ERRORLEVEL%
