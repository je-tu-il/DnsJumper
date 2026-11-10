@echo off
setlocal EnableDelayedExpansion
title DNS Jumper - Cloudflare ^& Benchmark Rapide

:: ============================================================================
:: Verification et elevation des privileges Administrateur
:: ============================================================================
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo.
    echo ========================================================================
    echo  DNS JUMPER - ELEVATION DES DROITS ADMINISTRATEUR REQUISE
    echo ========================================================================
    echo  Modification des serveurs DNS requiert les droits d'administration.
    echo  Demande d'autorisation UAC en cours...
    echo ========================================================================
    echo.
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process cmd -ArgumentList '/c \"\"%~f0\" %*\"' -Verb RunAs"
    if %errorlevel% neq 0 (
        echo [ERREUR] L'elevation a echoue ou a ete refusee.
        echo Veuillez faire un clic droit sur "%~nx0" puis cliquer sur "Executer en tant qu'administrateur".
        echo.
        pause
    )
    exit /b
)

:: Passage de l'environnement au bloc PowerShell integre
set "CURRENT_BAT_PATH=%~f0"
set "SCRIPT_ARGS=%*"

powershell -NoProfile -ExecutionPolicy Bypass -Command "$bat = $env:CURRENT_BAT_PATH; $content = [System.IO.File]::ReadAllText($bat, [System.Text.Encoding]::UTF8); $marker = '<# ::POWERSHELL_PAYLOAD:: #>'; $idx = $content.LastIndexOf($marker); if ($idx -ge 0) { & ([scriptblock]::Create($content.Substring($idx + $marker.Length))) } else { Write-Error 'Erreur: Charge utile introuvable.'; pause }"
exit /b

<# ::POWERSHELL_PAYLOAD:: #>
# ============================================================================
# DNS JUMPER - MOTEUR POWERSHELL EMBARQUE
# ============================================================================

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$Host.UI.RawUI.WindowTitle = "DNS Jumper - Cloudflare & Benchmark"

$TaskName = "DnsJumper_AutoCloudflare"
$BatPath = $env:CURRENT_BAT_PATH
$CliArgs = $env:SCRIPT_ARGS

# --- Definition des serveurs DNS de reference ---
$DnsCatalog = @(
    @{ 
        Name        = "Cloudflare"
        Primary     = "1.1.1.1"
        Secondary   = "1.0.0.1"
        V6Primary   = "2606:4700:4700::1111"
        V6Secondary = "2606:4700:4700::1001"
        Description = "Ultra-rapide et respectueux de la vie privee (1.1.1.1)"
    },
    @{ 
        Name        = "Google Public DNS"
        Primary     = "8.8.8.8"
        Secondary   = "8.8.4.4"
        V6Primary   = "2001:4860:4860::8888"
        V6Secondary = "2001:4860:4860::8844"
        Description = "Haute disponibilite mondiale"
    },
    @{ 
        Name        = "Quad9"
        Primary     = "9.9.9.9"
        Secondary   = "149.112.112.112"
        V6Primary   = "2620:fe::fe"
        V6Secondary = "2620:fe::9"
        Description = "Securite accrue avec blocage automatique des malwares"
    },
    @{ 
        Name        = "OpenDNS (Cisco)"
        Primary     = "208.67.222.222"
        Secondary   = "208.67.220.220"
        V6Primary   = "2620:119:35::35"
        V6Secondary = "2620:119:53::53"
        Description = "Fiable, avec filtrage anti-hameconnage"
    },
    @{ 
        Name        = "AdGuard DNS"
        Primary     = "94.140.14.14"
        Secondary   = "94.140.15.15"
        V6Primary   = "2a10:50c0::ad1:ff"
        V6Secondary = "2a10:50c0::ad2:ff"
        Description = "Bloque les publicites et les traceurs"
    }
)

# --- Fonctions de gestion du reseau ---

function Get-ActiveAdapters {
    return Get-NetAdapter | Where-Object { 
        $_.Status -ne 'Disabled' -and 
        $_.InterfaceDescription -notmatch 'Virtual|Loopback|Hyper-V|TAP-Windows|PANGP|WireGuard'
    }
}

function Apply-DnsToAdapters ($p4, $s4, $p6, $s6, $dnsName, $silent = $false) {
    if (-not $silent) {
        Write-Host ""
        Write-Host ">>> Application de $dnsName sur toutes les cartes reseau..." -ForegroundColor Cyan
    }

    $adapters = Get-ActiveAdapters
    if (-not $adapters) {
        $adapters = Get-NetAdapter | Where-Object { $_.Status -ne 'Disabled' }
    }

    if (-not $adapters) {
        if (-not $silent) {
            Write-Host "[!] Aucune carte reseau active detectee." -ForegroundColor Red
        }
        return
    }

    foreach ($adapter in $adapters) {
        if (-not $silent) {
            Write-Host ("  [+] Configuration de : " + $adapter.Name + " (" + $adapter.InterfaceDescription + ") ... ") -NoNewline
        }
        
        $configured = $false
        try {
            # Application IPv4
            if ($s4) {
                Set-DnsClientServerAddress -InterfaceIndex $adapter.ifIndex -ServerAddresses @($p4, $s4) -ErrorAction Stop
            } else {
                Set-DnsClientServerAddress -InterfaceIndex $adapter.ifIndex -ServerAddresses @($p4) -ErrorAction Stop
            }
            $configured = $true
        } catch {
            # Tentative via netsh en cas de contrainte
            try {
                $null = & netsh interface ip set dns name="$($adapter.Name)" static $p4 validate=no 2>&1
                if ($s4) {
                    $null = & netsh interface ip add dns name="$($adapter.Name)" $s4 index=2 validate=no 2>&1
                }
                $configured = $true
            } catch {}
        }

        # Configuration IPv6 si disponible
        if ($p6 -and $s6) {
            try {
                Set-DnsClientServerAddress -InterfaceIndex $adapter.ifIndex -ServerAddresses @($p4, $s4, $p6, $s6) -ErrorAction SilentlyContinue
            } catch {
                try {
                    $null = & netsh interface ipv6 set dns name="$($adapter.Name)" static $p6 validate=no 2>&1
                    $null = & netsh interface ipv6 add dns name="$($adapter.Name)" $s6 index=2 validate=no 2>&1
                } catch {}
            }
        }

        if (-not $silent) {
            if ($configured) {
                Write-Host "SUCCES" -ForegroundColor Green
            } else {
                Write-Host "ECHEC" -ForegroundColor Red
            }
        }
    }

    # Flush du cache DNS
    try {
        Clear-DnsClientCache -ErrorAction SilentlyContinue
    } catch {}

    if (-not $silent) {
        Write-Host ""
        Write-Host "Cache DNS Windows vide avec succes." -ForegroundColor Green
        Write-Host "Le DNS $dnsName est desormais applique a l'ensemble de vos reseaux !" -ForegroundColor Green
    }
}

function Reset-AllDnsToDhcp ($silent = $false) {
    if (-not $silent) {
        Write-Host ""
        Write-Host ">>> Reinitialisation des DNS en mode automatique (DHCP / Box FAI)..." -ForegroundColor Cyan
    }

    $adapters = Get-NetAdapter | Where-Object { $_.Status -ne 'Disabled' }
    foreach ($adapter in $adapters) {
        if (-not $silent) {
            Write-Host ("  [+] Remise en DHCP pour : " + $adapter.Name + " ... ") -NoNewline
        }
        try {
            Set-DnsClientServerAddress -InterfaceIndex $adapter.ifIndex -ResetServerAddresses -ErrorAction Stop
            if (-not $silent) { Write-Host "OK" -ForegroundColor Green }
        } catch {
            try {
                $null = & netsh interface ip set dns name="$($adapter.Name)" dhcp 2>&1
                $null = & netsh interface ipv6 set dns name="$($adapter.Name)" dhcp 2>&1
                if (-not $silent) { Write-Host "OK (netsh)" -ForegroundColor Green }
            } catch {
                if (-not $silent) { Write-Host "Echec" -ForegroundColor Red }
            }
        }
    }

    try { Clear-DnsClientCache -ErrorAction SilentlyContinue } catch {}

    if (-not $silent) {
        Write-Host ""
        Write-Host "Toutes les cartes reseaux sont remises en configuration DNS automatique (DHCP)." -ForegroundColor Green
    }
}

# --- Fonctions Tache Planifiee / Demarrage Windows ---

function Check-AutoStartActive {
    $out = & schtasks.exe /query /tn $TaskName 2>$null
    return ($LASTEXITCODE -eq 0)
}

function Enable-AutoStart {
    $script = $BatPath
    $trArg = 'cmd.exe /c \"\"' + $script + '\"\" --silent-apply'
    & schtasks.exe /create /tn $TaskName /tr $trArg /sc onlogon /rl highest /f 2>$null | Out-Null
    return (Check-AutoStartActive)
}

function Disable-AutoStart {
    & schtasks.exe /delete /tn $TaskName /f 2>$null | Out-Null
    return (-not (Check-AutoStartActive))
}

function Toggle-AutoStartUI {
    Write-Host ""
    if (Check-AutoStartActive) {
        Write-Host "Desactivation de l'application automatique au demarrage..." -ForegroundColor Cyan
        if (Disable-AutoStart) {
            Write-Host "[OK] L'application automatique au demarrage de Windows a ete DESACTIVEE." -ForegroundColor Yellow
        } else {
            Write-Host "[ERREUR] Impossible de supprimer la tache planifiee." -ForegroundColor Red
        }
    } else {
        Write-Host "Activation de l'application automatique au demarrage..." -ForegroundColor Cyan
        if (Enable-AutoStart) {
            Write-Host "[OK] L'application automatique au demarrage de Windows a ete ACTIVEE !" -ForegroundColor Green
            Write-Host "     Cloudflare (1.1.1.1) sera applique automatiquement a toute nouvelle carte" -ForegroundColor Gray
            Write-Host "     ou connexion reseau presente et future a chaque ouverture de session." -ForegroundColor Gray
        } else {
            Write-Host "[ERREUR] Impossible de creer la tache planifiee." -ForegroundColor Red
        }
    }
}

# --- Benchmark de vitesse DNS ---

function Run-DnsBenchmark {
    Write-Host ""
    Write-Host "========================================================================" -ForegroundColor Cyan
    Write-Host "                      BENCHMARK DES SERVEURS DNS" -ForegroundColor Cyan
    Write-Host "========================================================================" -ForegroundColor Cyan
    Write-Host " Mesure du temps reel de resolution DNS (2 requetes par serveur)..." -ForegroundColor Gray
    Write-Host ""

    $serversToTest = @()
    foreach ($s in $DnsCatalog) {
        $serversToTest += $s
    }

    # Detection du DNS actuel de la machine
    $currentIpv4 = (Get-DnsClientServerAddress -AddressFamily IPv4 | Where-Object { $_.ServerAddresses.Count -gt 0 } | Select-Object -ExpandProperty ServerAddresses | Where-Object { $_ -ne '1.1.1.1' -and $_ -ne '1.0.0.1' } | Select-Object -First 1)
    if ($currentIpv4) {
        $serversToTest += @{
            Name        = "DNS Actuel (Box/FAI)"
            Primary     = $currentIpv4
            Secondary   = ""
            V6Primary   = ""
            V6Secondary = ""
            Description = "Configuration DNS actuellement utilisee"
        }
    }

    $results = @()
    $testDomains = @('google.com', 'cloudflare.com')

    for ($i = 0; $i -lt $serversToTest.Count; $i++) {
        $server = $serversToTest[$i]
        $prefix = ("  [{0}/{1}] {2} ({3})" -f ($i + 1), $serversToTest.Count, $server.Name, $server.Primary)
        Write-Host ($prefix.PadRight(46) + "... ") -NoNewline

        $latencies = @()
        foreach ($d in $testDomains) {
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            try {
                $null = Resolve-DnsName -Name $d -Server $server.Primary -Type A -QuickTimeout -ErrorAction Stop
                $sw.Stop()
                $latencies += $sw.ElapsedMilliseconds
            } catch {
                $sw.Stop()
            }
        }

        if ($latencies.Count -gt 0) {
            $avg = [math]::Round(($latencies | Measure-Object -Average).Average)
            Write-Host ("{0} ms" -f $avg) -ForegroundColor Yellow
            $results += [PSCustomObject]@{
                Name        = $server.Name
                Primary     = $server.Primary
                Secondary   = $server.Secondary
                V6Primary   = $server.V6Primary
                V6Secondary = $server.V6Secondary
                Latency     = $avg
                Success     = $true
            }
        } else {
            Write-Host "Inaccessible / Echec" -ForegroundColor Red
            $results += [PSCustomObject]@{
                Name        = $server.Name
                Primary     = $server.Primary
                Secondary   = $server.Secondary
                V6Primary   = $server.V6Primary
                V6Secondary = $server.V6Secondary
                Latency     = 999999
                Success     = $false
            }
        }
    }

    $sorted = $results | Sort-Object Latency

    Write-Host ""
    Write-Host "========================================================================" -ForegroundColor Gray
    Write-Host "                       CLASSEMENT PAR VITESSE" -ForegroundColor Gray
    Write-Host "========================================================================" -ForegroundColor Gray
    Write-Host (" {0}  {1}  {2}  {3}" -f "Rang", "Serveur DNS".PadRight(24), "Adresse IP".PadRight(18), "Latence".PadLeft(10)) -ForegroundColor DarkGray
    Write-Host ("-" * 72) -ForegroundColor DarkGray

    $rank = 1
    $winner = $null

    foreach ($res in $sorted) {
        $latText = if ($res.Success) { "$($res.Latency) ms" } else { "Inaccessible" }
        $line = ("  #{0,-2} {1}  {2}  {3}" -f $rank, $res.Name.PadRight(24), $res.Primary.PadRight(18), $latText.PadLeft(10))

        if ($rank -eq 1 -and $res.Success) {
            $winner = $res
            # Affichage en VERT du DNS le plus rapide, comme demande explicitement par l'utilisateur
            Write-Host ($line + "  <=== [LE PLUS RAPIDE !]") -ForegroundColor Green
        } else {
            if ($res.Success) {
                Write-Host $line -ForegroundColor White
            } else {
                Write-Host $line -ForegroundColor DarkRed
            }
        }
        $rank++
    }
    Write-Host ("=" * 72) -ForegroundColor Gray

    if ($winner) {
        Write-Host ""
        Write-Host ("  >>> Le DNS le plus rapide est : " + $winner.Name + " (" + $winner.Latency + " ms) <<<") -ForegroundColor Green
        Write-Host ""
        $rep = Read-Host "  Voulez-vous appliquer ce DNS gagnant sur TOUTES vos cartes reseau ? (O/N)"
        if ($rep -eq 'O' -or $rep -eq 'o') {
            Apply-DnsToAdapters $winner.Primary $winner.Secondary $winner.V6Primary $winner.V6Secondary $winner.Name
        } else {
            Write-Host "  Application annulee." -ForegroundColor Gray
        }
    }
}

# --- Mode silencieux pour la tache de demarrage ---
if ($CliArgs -match '--silent-apply') {
    # Application automatique de Cloudflare
    $cf = $DnsCatalog[0]
    Apply-DnsToAdapters $cf.Primary $cf.Secondary $cf.V6Primary $cf.V6Secondary $cf.Name $true
    exit 0
}

# --- Boucle principale du Menu ---
do {
    Clear-Host
    $isAuto = Check-AutoStartActive
    $autoStatusText = if ($isAuto) { "[ACTIF]" } else { "[INACTIF]" }
    $autoStatusColor = if ($isAuto) { "Green" } else { "DarkYellow" }

    Write-Host "========================================================================" -ForegroundColor Cyan
    Write-Host "                   DNS JUMPER - OPTIMISATION DU RESEAU                 " -ForegroundColor White
    Write-Host "========================================================================" -ForegroundColor Cyan

    $adapters = Get-ActiveAdapters
    $adapterNames = ($adapters | ForEach-Object { $_.Name }) -join ", "
    if (-not $adapterNames) { $adapterNames = "Aucune carte detectee" }
    Write-Host (" Cartes reseau detectees : " + $adapterNames) -ForegroundColor Gray
    Write-Host -NoNewline " Application au demarrage : " -ForegroundColor Gray
    Write-Host $autoStatusText -ForegroundColor $autoStatusColor
    Write-Host "========================================================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  [1] Mettre le DNS Cloudflare (1.1.1.1) sur TOUS les reseaux" -ForegroundColor Yellow
    Write-Host "      (Option automatique pour les reseaux presents et futurs)" -ForegroundColor DarkGray
    Write-Host ""
    Write-Host "  [2] Tester les DNS et trouver le plus rapide" -ForegroundColor Yellow
    Write-Host "      (Affiche les tests en temps reel et met en VERT le gagnant)" -ForegroundColor DarkGray
    Write-Host ""
    Write-Host -NoNewline "  [3] Demarrage Windows : Activer / Desactiver l'application automatique " -ForegroundColor Yellow
    Write-Host $autoStatusText -ForegroundColor $autoStatusColor
    Write-Host "      (Garantit Cloudflare sur tout nouveau reseau ou dongle au demarrage)" -ForegroundColor DarkGray
    Write-Host ""
    Write-Host "  [4] Reinitialiser en DNS automatique (DHCP / Box FAI)" -ForegroundColor Yellow
    Write-Host "      (Retablit les DNS par defaut de votre fournisseur)" -ForegroundColor DarkGray
    Write-Host ""
    Write-Host "  [0] Quitter" -ForegroundColor White
    Write-Host ""
    Write-Host "========================================================================" -ForegroundColor Cyan

    $choice = Read-Host " Entrez votre choix [0-4]"

    switch ($choice) {
        "1" {
            $cf = $DnsCatalog[0]
            Apply-DnsToAdapters $cf.Primary $cf.Secondary $cf.V6Primary $cf.V6Secondary $cf.Name
            
            # Proposition pour les futurs reseaux si l'option au demarrage n'est pas activee
            if (-not (Check-AutoStartActive)) {
                Write-Host ""
                Write-Host "Pour appliquer Cloudflare a TOUS les futurs reseaux (nouvelle box, Wi-Fi, cle 4G/USB) :" -ForegroundColor Cyan
                $rep = Read-Host "Voulez-vous activer l'application automatique a chaque demarrage de Windows ? (O/N)"
                if ($rep -eq 'O' -or $rep -eq 'o') {
                    if (Enable-AutoStart) {
                        Write-Host "[OK] Active ! Vos futurs reseaux seront automatiquement configures." -ForegroundColor Green
                    }
                }
            }
            Write-Host ""
            Read-Host "Appuyez sur Entree pour revenir au menu..."
        }
        "2" {
            Run-DnsBenchmark
            Write-Host ""
            Read-Host "Appuyez sur Entree pour revenir au menu..."
        }
        "3" {
            Toggle-AutoStartUI
            Write-Host ""
            Read-Host "Appuyez sur Entree pour revenir au menu..."
        }
        "4" {
            Reset-AllDnsToDhcp
            if (Check-AutoStartActive) {
                Write-Host ""
                $rep = Read-Host "L'option au demarrage est active. Voulez-vous aussi la desactiver ? (O/N)"
                if ($rep -eq 'O' -or $rep -eq 'o') {
                    Disable-AutoStart | Out-Null
                    Write-Host "[OK] Option au demarrage desactivee." -ForegroundColor Yellow
                }
            }
            Write-Host ""
            Read-Host "Appuyez sur Entree pour revenir au menu..."
        }
        "0" {
            Write-Host ""
            Write-Host "Au revoir !" -ForegroundColor Cyan
            Start-Sleep -Seconds 1
            exit 0
        }
        default {
            Write-Host "Choix non reconnu. Veuillez choisir entre 0 et 4." -ForegroundColor Red
            Start-Sleep -Seconds 1
        }
    }
} while ($true)
