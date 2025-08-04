# Microsoft Azure - Nested Virtualisation
Image definitions and terraform code supporting my [Blog](https://akingscote.co.uk/posts/azure-nested-virtualization-on-prem/) and [Video demonstration](https://www.youtube.com/watch?v=D6Jf8D_AHtg).

The `hyperVWindowsServer2025` directory contains the packer definition, which will:
1. Configure hypervisor launch type to automatic 
2. Install Hyper-V role
3. Enable enhanced session mode for Hyper V
4. Automatically set mounted disks to offline
5. Install SSHd
6. Sysprep
You can run the `build.sh` script to build the image.

The terraform directories won't work out the box, as i've removed a bunch of hardcoded variables. But they are here as a reference.

The `base` directory, will deploy the above VM image with the appropriate SKU. It'll also create a storage account with a container, and a SAS token which can be used to upload `.vhd` files to the container.


The `range` directory contains the code to deploy the above image, but with mounted disks based on the `.vhd` files in the expected storage account.
