#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"
$Group = "Direction"; $User = "dgwin"
$Path  = "C:\Partages\Direction"; $Share = "Direction"
$PC    = $env:COMPUTERNAME

# Groupe et utilisateur (crees seulement s'ils n'existent pas)
if (-not (Get-LocalGroup -Name $Group -ErrorAction SilentlyContinue)) {
    New-LocalGroup -Name $Group -Description "TP SMARTTECH" | Out-Null
}
if (-not (Get-LocalUser -Name $User -ErrorAction SilentlyContinue)) {
    $pw = Read-Host "Mot de passe pour $User" -AsSecureString
    New-LocalUser -Name $User -Password $pw -PasswordNeverExpires `
        -UserMayNotChangePassword -Description "TP SMARTTECH" | Out-Null
}
if (-not (Get-LocalGroupMember -Group $Group -Member $User -ErrorAction SilentlyContinue)) {
    Add-LocalGroupMember -Group $Group -Member $User
}

# Dossier et droits NTFS (SID : independant de la langue de Windows)
New-Item -ItemType Directory -Path $Path -Force | Out-Null
$admins = New-Object System.Security.Principal.SecurityIdentifier("S-1-5-32-544")
$system = New-Object System.Security.Principal.SecurityIdentifier("S-1-5-18")
$grp    = (Get-LocalGroup -Name $Group).SID
$inh    = "ContainerInherit,ObjectInherit"

$acl = Get-Acl $Path
$acl.SetAccessRuleProtection($true, $false)
foreach ($a in @($acl.Access)) { [void]$acl.RemoveAccessRule($a) }
foreach ($r in @(@($admins,"FullControl"), @($system,"FullControl"), @($grp,"Modify"))) {
    $rule = New-Object System.Security.AccessControl.FileSystemAccessRule(
        $r[0], $r[1], $inh, "None", "Allow")
    $acl.AddAccessRule($rule)
}
Set-Acl -Path $Path -AclObject $acl

# Partage SMB : droits limites au groupe, chiffrement impose
if (Get-SmbShare -Name $Share -ErrorAction SilentlyContinue) { Remove-SmbShare -Name $Share -Force }
New-SmbShare -Name $Share -Path $Path -ChangeAccess "$PC\$Group" -EncryptData $true | Out-Null

# SMBv1 desactive, signature obligatoire
Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force
Set-SmbServerConfiguration -RequireSecuritySignature $true -Force

# Reseau : profil prive de la carte host-only (trouvee par son IP) et pare-feu limite
$ip = Get-NetIPAddress -IPAddress 192.168.56.1 -ErrorAction SilentlyContinue
if ($ip) {
    try { Set-NetConnectionProfile -InterfaceIndex $ip.InterfaceIndex -NetworkCategory Private }
    catch { Write-Warning "Profil reseau non modifie : $($_.Exception.Message)" }
} else {
    Write-Warning "192.168.56.1 introuvable : demarrez les VMs / verifiez la carte host-only."
}
Set-NetFirewallRule -Name "FPS-SMB-In-TCP" -Enabled True -Profile Any `
    -RemoteAddress 192.168.56.0/24

Write-Host "Partage \\$PC\$Share pret."