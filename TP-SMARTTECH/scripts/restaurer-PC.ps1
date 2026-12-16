# Remise en etat de PC-WIN apres le TP SMARTTECH
Remove-SmbShare -Name "Direction" -Force -ErrorAction SilentlyContinue
Get-DnsClientNrptRule | Where-Object { $_.Comment -eq "TP SMARTTECH" } | Remove-DnsClientNrptRule -Force
Set-NetFirewallRule -DisplayGroup "Partage de fichiers et d’imprimantes" -Enabled False
Remove-LocalGroupMember -Group "Direction" -Member "dg" -ErrorAction SilentlyContinue
Remove-LocalUser -Name "dg" -ErrorAction SilentlyContinue
Remove-LocalGroup -Name "Direction" -ErrorAction SilentlyContinue
Remove-Item "C:\Partages" -Recurse -Force -ErrorAction SilentlyContinue
Remove-NetIPAddress -InterfaceAlias "Ethernet 2" -AddressFamily IPv4 -Confirm:$false -ErrorAction SilentlyContinue
Set-NetIPInterface -InterfaceAlias "Ethernet 2" -Dhcp Enabled
Clear-DnsClientCache
Write-Host "PC-WIN remis en etat."
