{
  myLib,
  self,
  ...
}: {
  flake.nixosConfigurations.cardboard = myLib.mkNixosHost {
    modules = with self.nixosModules; [
      self.userModules.max.nixosModule
      self.userModules.guest.nixosModule

      kde-wallet
      plasma

      brave
      design
      gaming
      media
      virtualisation
      sunshine-moonlight

      mullvad
      uxplay
      flatpak

      surface-build-machine
      ink-build-machine
      stylix
      sops
      home-manager
      nix

      terminal-tools
      fonts
      bluetooth
      grub
      intel
      system-general

      self.inputs.disko.nixosModules.disko
      self.diskoConfigurations.cardboard
      ./_config.nix
      ./_hardware.nix
    ];
  };
}
