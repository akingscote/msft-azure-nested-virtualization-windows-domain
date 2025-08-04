# disk 0 willl be the OS
# disk 1 will be the temporary disk
# additional disks need to be offline
# Generation 2 VMs automatically include one SCSI controller (ControllerNumber 0)
# each SCSI controller supports up to 64 disks

New-VMSwitch -Name "Internal" -SwitchType Internal

# Windows Domain Controller
Set-Disk -Number 2 -IsOffline $true
New-VM -Name "WindowsServerDC" -MemoryStartupBytes 4GB -Generation 2 -NoVHD -SwitchName "Internal"
Add-VMHardDiskDrive -VMName "WindowsServerDC" -DiskNumber 2 -ControllerType SCSI -ControllerNumber 0 -ControllerLocation 1
Set-VMFirmware -VMName "WindowsServerDC" -EnableSecureBoot Off -FirstBootDevice $(Get-VMHardDiskDrive -VMName "WindowsServerDC")
Set-VM -Name "WindowsServerDC" -AutomaticStartAction Start -AutomaticStartDelay 30
Start-VM -Name "WindowsServerDC"

Start-Sleep -Seconds 5

# Windows Domain Member
Set-Disk -Number 3 -IsOffline $true
New-VM -Name "WindowsServerMember" -MemoryStartupBytes 4GB -Generation 2 -NoVHD -SwitchName "Internal"
Add-VMHardDiskDrive -VMName "WindowsServerMember" -DiskNumber 3 -ControllerType SCSI -ControllerNumber 0 -ControllerLocation 1
Set-VMFirmware -VMName "WindowsServerMember" -EnableSecureBoot Off -FirstBootDevice $(Get-VMHardDiskDrive -VMName "WindowsServerMember")
Set-VM -Name "WindowsServerMember" -AutomaticStartAction Start -AutomaticStartDelay 30
Start-VM -Name "WindowsServerMember"