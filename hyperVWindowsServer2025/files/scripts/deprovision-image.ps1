# Description
# This script runs Sysprep and waits for it to complete
#
# Must deprovision in order for the image to be usable.
# No longer need to wait for the WindowsAzureTelemetryService service to run as its wrapped in the RdAgent service
# https://www.packer.io/docs/builders/azure/arm#windows
Write-Verbose '>>> Waiting for GA Service (RdAgent) to start ...' -Verbose
while ((Get-Service RdAgent).Status -ne 'Running') { Start-Sleep -s 5 }
Write-Verbose '>>> Waiting for GA Service (WindowsAzureGuestAgent) to start ...' -Verbose
while ((Get-Service WindowsAzureGuestAgent).Status -ne 'Running') { Start-Sleep -s 5 }
Write-Verbose '>>> Sysprepping VM ...' -Verbose
#if( Test-Path -Path $Env:SystemRoot\system32\Sysprep\unattend.xml ) {
#  Write-Verbose '>>> Delete Unattend file' -Verbose
#  Remove-Item -Path $Env:SystemRoot\system32\Sysprep\unattend.xml -Force
#}
& $Env:SystemRoot\System32\Sysprep\Sysprep.exe /oobe /generalize /quiet /quit /mode:vm
while($true) {
  $imageState = (Get-ItemProperty HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Setup\State).ImageState
  Write-Verbose $imageState -Verbose
  if ($imageState -eq 'IMAGE_STATE_GENERALIZE_RESEAL_TO_OOBE') { break }
  Start-Sleep -s 10
}
Write-Verbose '>>> Sysprep complete ...' -Verbose
