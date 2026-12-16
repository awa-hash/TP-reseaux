#Requires -RunAsAdministrator
# Remise en etat du PC Windows apres le TP de synthese SMARTTECH.
# Relancable sans erreur : chaque etape verifie d'abord que l'element existe.
# A lancer UNIQUEMENT apres la demonstration.
$ErrorActionPreference = "Continue"

function Ok($m)   { Write-Host "[OK] $m" -ForegroundColor Green }
function Skip($m) { Write-Host "[--] $m" -ForegroundColor DarkGray }

# 1. Connexions SMB ouvertes (lecteurs reseau de test)
net use * /delete /y 2>$null | Out-Null
Ok "connexions SMB fermees"

# 2. Partage SMB Direction
if (Get-SmbShare -Name "Direction" -ErrorAction SilentlyContinue) {
    Remove-SmbShare -Name "Direction" -Force
    Ok "partage Direction supprime"
} else { Skip "partage Direction deja absent" }

# 3. Utilisateur et groupe du TP
if (Get-LocalUser -Name "dgwin" -ErrorAction SilentlyContinue) {
    Remove-LocalUser -Name "dgwin"
    Ok "utilisateur dgwin supprime"
} else { Skip "utilisateur dgwin deja absent" }

if (Get-LocalGroup -Name "Direction" -ErrorAction SilentlyContinue) {
    Remove-LocalGroup -Name "Direction"
    Ok "groupe Direction supprime"
} else { Skip "groupe Direction deja absent" }

# 4. Dossier partage
if (Test-Path "C:\Partages") {
    Remove-Item "C:\Partages" -Recurse -Force
    Ok "dossier C:\Partages supprime"
} else { Skip "dossier C:\Partages deja absent" }

# 5. Reglages SMB : la signature obligatoire revient a sa valeur par defaut.
#    SMBv1 reste DESACTIVE (etat plus sur que celui de depart).
Set-SmbServerConfiguration -RequireSecuritySignature $false -Force
Ok "signature SMB obligatoire retiree ; SMBv1 reste desactive"

# 6. Pare-feu : la regle SMB entrante n'est plus limitee au reseau host-only
$fw = Get-NetFirewallRule -Name "FPS-SMB-In-TCP" -ErrorAction SilentlyContinue
if ($fw) {
    Set-NetFirewallRule -Name "FPS-SMB-In-TCP" -RemoteAddress Any
    Disable-NetFirewallRule -Name "FPS-SMB-In-TCP"
    Ok "regle pare-feu SMB remise a Any et desactivee"
} else { Skip "regle pare-feu FPS-SMB-In-TCP introuvable" }

# 7. Regle NRPT .glsi.lan
$nrpt = Get-DnsClientNrptRule | Where-Object { $_.Namespace -eq ".glsi.lan" }
if ($nrpt) {
    $nrpt | Remove-DnsClientNrptRule -Force
    Ok "regle NRPT .glsi.lan supprimee"
} else { Skip "regle NRPT .glsi.lan deja absente" }
Clear-DnsClientCache

# 8. OPTIONNEL (decommenter seulement si necessaire) :
#    carte host-only de nouveau en DHCP (a ne faire qu'en tout dernier)
# Set-NetIPInterface -InterfaceAlias "Ethernet 3" -Dhcp Enabled
# Remove-NetIPAddress -InterfaceAlias "Ethernet 3" -IPAddress 192.168.56.1 -Confirm:$false

# Verification finale
Write-Host ""
Write-Host "== Verification ==" -ForegroundColor Cyan
"Partage Direction  : " + [bool](Get-SmbShare -Name "Direction" -ErrorAction SilentlyContinue)
"Utilisateur dgwin  : " + [bool](Get-LocalUser -Name "dgwin" -ErrorAction SilentlyContinue)
"Groupe Direction   : " + [bool](Get-LocalGroup -Name "Direction" -ErrorAction SilentlyContinue)
"Dossier C:\Partages: " + (Test-Path "C:\Partages")
"Regle NRPT         : " + [bool](Get-DnsClientNrptRule | Where-Object { $_.Namespace -eq ".glsi.lan" })
"SMBv1 active       : " + (Get-SmbServerConfiguration).EnableSMB1Protocol
Write-Host "Attendu : tout a False." -ForegroundColor Cyan