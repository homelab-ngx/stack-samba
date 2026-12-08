# stack-samba

[Samba](https://www.samba.org) file shares as a stack for
[homelab-ngx](https://github.com/homelab-ngx/homelab-ngx). macOS, Windows,
Linux and Home Assistant mount them over SMB.

Each folder you add to the stack on its page is one share, under the name
you give it. Clients log in as one user, `smb`, with the password you set.

## Getting started

1. Add the stack: `homelab stacks add github:homelab-ngx/stack-samba`, or
   Add stack on the dashboard's Stacks page.
2. Set `SMB_PASSWORD` on the stack's page.
3. Under Path mappings, press Add mapping, choose Path, pick a host folder
   and give the share a name. Repeat for each share.
4. Approve the grants and start the stack. A share added later is served
   from the stack's next restart.
5. Connect to `smb://<host address>/<name>` (`\\<host address>\<name>` on
   Windows) as `smb`.

From a shell, step 3 is
`homelab stacks folder add samba /var/mnt/pool/photos photos --read-write`.

The stack needs a homelab-ngx release that reads manifest version 15.

## Files and owners

A new file or folder gets the owner of the folder it is made in and the
group of the shared folder. What clients write is owned on the host by
whoever owns the shared folder, so other stacks that use the same folder
can read it. The stack names no user or group id; it reads them from the
folders at each start.

Samba works as root inside the stack to do this. A client logged in as
`smb` can change anything in a share it can write to.

## Limits

- One user. Every client uses the same password.
- Windows lists the stack under Network by WS-Discovery (wsdd), through
  the host's discovery relay. Finder and Linux file managers list it by
  mDNS, which the host announces for it under the host's name, or the
  name you give in `SMB_NAME`.
- SMB2 or later. SMB1 clients cannot connect.
- No Time Machine target.
- The LAN can always connect. Tick VPN or Tailnet in `SMB_CLIENTS`, or
  add addresses there, to let others in.

<!-- manifest:start -->
<!-- Made from homelab-stack.json. Change the manifest, not these lines. -->

Samba SMB file server with LAN discovery for Windows and macOS.

## Services

- [Samba](https://www.samba.org) (`samba-smbd.service`): SMB file server for sharing directories across Windows, macOS and Linux.

## Grants

You approve each of these before the stack starts.

- Port: 445/tcp on the host to port 445 in the stack, from the LAN of the host, the addresses you give in `SMB_CLIENTS`.
- Port: 5357/tcp on the host to port 5357 in the stack, from the LAN of the host.
- Discovery: WS-Discovery searches and announcements, for the Windows network, between the LAN of the host and the stack.
- Announce: the value of `SMB_NAME` (the host's name when empty) as `_smb._tcp` by mDNS on the LAN of the host, on port 445.
- Announce: the value of `SMB_NAME` (the host's name when empty) as `_device-info._tcp` by mDNS on the LAN of the host, with `model=MacSamba`.

## Variables

| Name | Kind | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `SMB_PASSWORD` | secret | yes |  | Password of the share user, smb, that clients log in as. |
| `SMB_NAME` | env | no |  | The name Finder and other clients show for the server. Empty: the host's name. |
| `SMB_CLIENTS` | address | no |  | Who else may connect on port 445, besides the LAN: the VPN, the tailnet or other addresses. |

## Shares

Each folder is one share, under the name you give it. Clients log in as smb.

You add each on the stack's page, under Path mappings: a host folder and a name. It is mounted at `/shares/<name>`, writable unless you change it, from the stack's next restart.

## Health

An update is kept when all of this holds, and rolled back when it does not.

- `samba-smbd.service` is active.

Manifest version 1.1, built with nixpkgs `nixos-unstable`. Runs on [homelab-ngx](https://github.com/homelab-ngx/homelab-ngx).

<!-- manifest:end -->

## License

MIT, see [LICENSE](LICENSE).
