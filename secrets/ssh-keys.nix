rec {
  yubikey1-ed25519-sk = "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIOFxsrj7vbKLYKqdApEGMbJWoGl77eS+ACQC/vKKWHYJAAAABHNzaDo= dv_correia@hotmail.com";

  dvcorreia = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIG4eQf9kO/8ylzg+wDmNSbe5ubhJ23XvmcKGbYKlPhw5 dv_correia@hotmail.com";
  work-laptop = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAsl/24Ulgv+lRkdQWLzO/haRiHu1TuFMO+hE09shxcc dvcorreia@SE1K1W42D0C36 (diogo.correia@siemens.com)";
  users = [ dvcorreia ];

  macbook-m3-pro = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKLdXLVtZ/HGcNTAKeE/FfCPDrS5sThJoRVy3VWC8zQB root@macbook-m3-pro";
  proart-7950x = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIfbL8KOx2NgGY+zyjuf8Br3TbSNDQH94+bCBEpIprkG root@proart-7950x";
  sines = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPH27q8PZj+P768SF7sDt7KA2pHR9YM6b0bVDpa3iRBq root@sines";
  rpi3b-home = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPoe1op7Ir4XLuEdd17AA6ZXi8SazeWrnYqyDl47bc3q root@rpi3b-home";
  nas = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGuR2m72OzecDDJwmM9Xjtt3lDO4Afkbql2r2XAn4aF4 root@nas";
  systems = [
    macbook-m3-pro
    proart-7950x
    sines
    rpi3b-home
    nas
  ];
}
