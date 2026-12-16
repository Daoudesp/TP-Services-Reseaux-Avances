# Configuration du partage Direction

$Groupe = "Direction"
$Utilisateur = "dg"
$Dossier = "C:\Partages\Direction"
$Partage = "Direction"

# Vérifier que le groupe existe
if (-not (Get-LocalGroup -Name $Groupe -ErrorAction SilentlyContinue)) {
    New-LocalGroup -Name $Groupe
}

# Vérifier que l'utilisateur existe
if (-not (Get-LocalUser -Name $Utilisateur -ErrorAction SilentlyContinue)) {
    throw "L'utilisateur dg n'existe pas. Création interrompue."
}

# Ajouter dg au groupe si nécessaire
$Membres = Get-LocalGroupMember -Group $Groupe
if (-not ($Membres.Name -contains "$env:COMPUTERNAME\$Utilisateur")) {
    Add-LocalGroupMember -Group $Groupe -Member $Utilisateur
}

# Créer le dossier s'il n'existe pas
New-Item -ItemType Directory -Path $Dossier -Force | Out-Null

# Créer le partage s'il n'existe pas
if (-not (Get-SmbShare -Name $Partage -ErrorAction SilentlyContinue)) {
    New-SmbShare -Name $Partage -Path $Dossier -FullAccess "$env:COMPUTERNAME\$Groupe"
}

# Configurer les droits du partage
$Acces = Get-SmbShareAccess -Name $Partage
foreach ($Entree in $Acces) {
    if ($Entree.AccountName -ne "$env:COMPUTERNAME\$Groupe") {
        Revoke-SmbShareAccess -Name $Partage -AccountName $Entree.AccountName -Force
    }
}

Grant-SmbShareAccess -Name $Partage `
    -AccountName "$env:COMPUTERNAME\$Groupe" `
    -AccessRight Full -Force

# Configurer les droits NTFS
icacls $Dossier /inheritance:r
icacls $Dossier /grant:r `
    "SYSTEM:(OI)(CI)(F)" `
    "BUILTIN\Administrateurs:(OI)(CI)(F)" `
    "${env:COMPUTERNAME}\${Groupe}:(OI)(CI)(M)"

Write-Host "Configuration du partage Direction terminée."