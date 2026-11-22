{
  description = "Samba file shares as a homelab service stack";

  # What the homelab daemon builds, on its base module and the nixpkgs
  # homelab-stack.json recommends. No inputs: Samba comes from that nixpkgs.
  outputs = _: {
    nixosModules.default = ./stack.nix;
  };
}
