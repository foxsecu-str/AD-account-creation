param (
    [switch]$Prod  # Passe en production si activé
)

Import-Module ActiveDirectory

# === Paramètres de log ===
$LogFolder = "C:\Temp"
if (-not (Test-Path $LogFolder)) { New-Item -ItemType Directory -Path $LogFolder | Out-Null }
$LogFile = Join-Path $LogFolder "AD_Creation_Log_$(Get-Date -Format yyyyMMdd_HHmmss).txt"

function Write-Log {
    param([string]$Message)
    $Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $FullMessage = "[$Timestamp] $Message"
    Write-Host $FullMessage
    Add-Content -Path $LogFile -Value $FullMessage
}

# === Fonction de création utilisateur ===
function New-ADUserSafe {
    param (
        [string]$Prenom,
        [string]$Nom,
        [int]$FormatLogin = 1,
        [string[]]$Groupes = @(),
        [switch]$WhatIfMode
    )

    $Prenom = $Prenom.Trim()
    $Nom = $Nom.Trim()
    $InitialePrenom = $Prenom.Substring(0,1).ToLower()
    $NomLower = $Nom.ToLower()

    switch ($FormatLogin) {
        1 { $SamAccountName = "$InitialePrenom.$NomLower" }
        2 { $SamAccountName = "[YourDomain].$InitialePrenom$NomLower" }
        default { throw "FormatLogin invalide" }
    }

    $DomaineMail = "[YourDomainHere]"
    $UPN = "$SamAccountName@$DomaineMail"

    # Gestion des doublons
    $BaseLogin = $SamAccountName
    $i = 1
    while (Get-ADUser -Filter "SamAccountName -eq '$SamAccountName'" -ErrorAction SilentlyContinue) {
        $SamAccountName = "$BaseLogin$i"
        $UPN = "$SamAccountName@$DomaineMail"
        $i++
    }

    Write-Log "Création du compte : $Prenom $Nom | Login final : $SamAccountName | UPN : $UPN"

    $MotDePasse = ConvertTo-SecureString "Your_default_password_here" -AsPlainText -Force
    $DomainParts = $DomaineMail.Split(".")
    $DCString = ($DomainParts | ForEach-Object { "DC=$_"} ) -join ","
    $OU = "OU=Utilisateurs,$DCString"

    if ($WhatIfMode) {
        New-ADUser `
            -Name "$Prenom $Nom" `
            -GivenName $Prenom `
            -Surname $Nom `
            -SamAccountName $SamAccountName `
            -UserPrincipalName $UPN `
            -EmailAddress $UPN `
            -AccountPassword $MotDePasse `
            -ChangePasswordAtLogon $false `
            -Enabled $true `
            -Path $OU `
            -WhatIf
        Write-Log "Simulation : compte créé en mode WhatIf"
    } else {
        New-ADUser `
            -Name "$Prenom $Nom" `
            -GivenName $Prenom `
            -Surname $Nom `
            -SamAccountName $SamAccountName `
            -UserPrincipalName $UPN `
            -EmailAddress $UPN `
            -AccountPassword $MotDePasse `
            -ChangePasswordAtLogon $false `
            -Enabled $true `
            -Path $OU
        Write-Log "Compte créé réellement"
    }

    # Ajout aux groupes
    foreach ($Groupe in $Groupes) {
        $ADGroup = Get-ADGroup -Filter "Name -eq '$Groupe'" -ErrorAction SilentlyContinue
        if ($ADGroup) {
            if ($WhatIfMode) {
                Add-ADGroupMember -Identity $ADGroup -Members $UPN -WhatIf
                Write-Log "Simulation : ajout de $UPN au groupe $($ADGroup.Name)"
            } else {
                Add-ADGroupMember -Identity $ADGroup -Members $UPN
                Write-Log "$UPN ajouté au groupe $($ADGroup.Name)"
            }
        } else {
            Write-Log "⚠ Impossible de trouver le groupe $Groupe"
        }
    }

    Write-Log "----------------------------------------"
}

# === Vérification mode PROD et confirmation humaine ===
$WhatIfMode = -not $Prod
if ($Prod) {
    Write-Host "MODE PRODUCTION ACTIVÉ" -ForegroundColor Red
    $Confirm = Read-Host "Tapez CREER pour continuer"
    if ($Confirm -ne "CREER") {
        Write-Log "PROD annulée par l'utilisateur"
        exit
    }
}

# === Mode hybride interactif / CSV ===
Write-Host "Choisir le mode :" -ForegroundColor Cyan
Write-Host "1 - Création interactive"
Write-Host "2 - Création en masse depuis CSV"
$Mode = Read-Host "Votre choix (1 ou 2)"

switch ($Mode) {
    "1" {
        $Prenom = Read-Host "Prénom"
        $Nom = Read-Host "Nom de famille"
        Write-Host "Choisir le format de login :" -ForegroundColor Yellow
        Write-Host "1 - premiere_lettre_prenom.nom"
        Write-Host "2 - [YourDomain].premiere_lettre_prenom_nom"
        $FormatLogin = [int](Read-Host "Votre choix (1 ou 2)")

        $AjouterGroupes = Read-Host "Ajouter l'utilisateur à des groupes AD ? (o/n)"
        $Groupes = @()
        if ($AjouterGroupes -eq "o") {
            $AllGroups = Get-ADGroup -Filter * | Select-Object -ExpandProperty Name
            do {
                $InputGrp = Read-Host "Tapez un nom de groupe (ou Enter pour finir)"
                if ($InputGrp -ne "") {
                    $Matches = $AllGroups | Where-Object { $_ -like "*$InputGrp*" }
                    if ($Matches.Count -eq 0) { Write-Host "Aucun groupe trouvé" }
                    elseif ($Matches.Count -eq 1) { $Groupes += $Matches; Write-Host "Ajouté : $Matches" }
                    else {
                        while ($Matches.Count -gt 1) {
                            Write-Host "Correspondances multiples :"
                            $Matches | ForEach-Object { Write-Host $_ }
                            $ChoixExact = Read-Host "Tapez le nom exact à ajouter"
                            if ($Matches -contains $ChoixExact) { $Groupes += $ChoixExact; break } 
                            else { Write-Host "Nom invalide, réessayez" -ForegroundColor Red }
                        }
                    }
                }
            } while ($InputGrp -ne "")
        }

        New-ADUserSafe -Prenom $Prenom -Nom $Nom -FormatLogin $FormatLogin -Groupes $Groupes -WhatIfMode:$WhatIfMode
    }

    "2" {
        $CSVPath = Read-Host "Chemin du fichier CSV"
        if (-not (Test-Path $CSVPath)) { Write-Host "Fichier introuvable"; exit }

        $Users = Import-Csv $CSVPath
        Write-Host "Création de $($Users.Count) comptes" -ForegroundColor Yellow
        foreach ($User in $Users) {
            $Groupes = @()
            if ($User.Groupes) { $Groupes = $User.Groupes -split ";" }
            New-ADUserSafe -Prenom $User.Prenom -Nom $User.Nom -FormatLogin [int]$User.FormatLogin -Groupes $Groupes -WhatIfMode:$WhatIfMode
        }
    }

    default { Write-Host "Choix invalide, script arrêté." }
}

Write-Host ""
Write-Host "=== Script terminé ===" -ForegroundColor Cyan
Write-Log "=== Fin du script ==="
