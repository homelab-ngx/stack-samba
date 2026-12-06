{ pkgs, ... }:
let
  # Each folder added to the stack under /shares is one share, named after
  # its mount point. Samba keeps them in its registry, written again at each
  # boot before smbd starts, so a folder added or removed on the host is a
  # share added or removed at the stack's next restart.
  writeShares = pkgs.writeShellScript "samba-shares" ''
    set -eu
    net=${pkgs.samba}/bin/net
    $net conf drop
    for dir in /shares/*/; do
      dir=''${dir%/}
      ${pkgs.util-linux}/bin/mountpoint -q "$dir" || continue
      name=''${dir##*/}
      writeable=y
      case ",$(${pkgs.util-linux}/bin/findmnt -no OPTIONS "$dir")," in
        *,ro,*) writeable=n ;;
      esac
      $net conf addshare "$name" "$dir" writeable=$writeable guest_ok=n
      $net conf setparm "$name" "valid users" smb
      # smbd works as root (see below), so a new file would get the share
      # user's own group, which means nothing on the host. It gets the
      # shared folder's group instead, by a name made for its gid here.
      gid=$(stat -c %g "$dir")
      group=$(getent group "$gid" | cut -d: -f1) || true
      if [ -z "$group" ]; then
        group=share-$gid
        groupadd -g "$gid" "$group"
      fi
      $net conf setparm "$name" "force group" "$group"
    done
  '';

  # The share user's password comes from the stack's SMB_PASSWORD secret.
  setPassword = pkgs.writeShellScript "samba-password" ''
    set -eu
    pw=$(cat /run/secrets/SMB_PASSWORD)
    printf '%s\n%s\n' "$pw" "$pw" | ${pkgs.samba}/bin/smbpasswd -s -a smb
  '';
in
{
  # One account the clients log in as. It owns nothing: smbd does its file
  # work as root (admin users), and a new file or folder takes the owner and
  # mode of the folder it is made in and the group of the shared folder. So
  # what the clients write stays owned by whoever owns it on the host.
  users.users.smb = {
    isSystemUser = true;
    group = "smb";
  };
  users.groups.smb = { };

  systemd.tmpfiles.rules = [ "d /shares 0755 root root -" ];

  services.samba = {
    enable = true;
    nmbd.enable = false;
    winbindd.enable = false;
    settings.global = {
      "server role" = "standalone server";
      "server min protocol" = "SMB2";
      "disable netbios" = "yes";
      "smb ports" = "445";
      "map to guest" = "Never";
      "load printers" = "no";
      "printing" = "bsd";
      "printcap name" = "/dev/null";
      "disable spoolss" = "yes";
      "admin users" = "smb";
      "inherit owner" = "unix only";
      "inherit permissions" = "yes";
      # Finder's metadata and resource forks, kept as extended attributes.
      "vfs objects" = "catia fruit streams_xattr";
      "fruit:metadata" = "stream";
      "fruit:model" = "MacSamba";
      "fruit:posix_rename" = "yes";
      "fruit:veto_appledouble" = "no";
      "fruit:nfs_aces" = "no";
      "fruit:wipe_intentionally_left_blank_rfork" = "yes";
      "fruit:delete_empty_adfiles" = "yes";
      "registry shares" = "yes";
    };
  };

  # Windows lists the stack under Network by WS-Discovery: the host relays
  # the LAN's probes here and wsdd's answers out (the discovery grant), and
  # Windows reads the details from wsdd on port 5357 (a port grant).
  services.samba-wsdd = {
    enable = true;
    discovery = false;
  };

  systemd.services.samba-shares = {
    description = "List the folders under /shares as Samba shares";
    wantedBy = [ "samba-smbd.service" ];
    before = [ "samba-smbd.service" ];
    path = [ pkgs.coreutils pkgs.getent pkgs.shadow ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = writeShares;
    };
  };

  systemd.services.samba-password = {
    description = "Set the share user's password";
    wantedBy = [ "samba-smbd.service" ];
    before = [ "samba-smbd.service" ];
    after = [ "samba-setup.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = setPassword;
    };
  };
}
