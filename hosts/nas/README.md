# nas

Home NAS following the [Perfect Media Server](https://perfectmediaserver.com/)
model: one filesystem per disk, pooled with `mergerfs`. Data lives in the
pool at `/mnt/storage`.

The boot SSD is managed by `disko`. Data disks are formatted by hand and never
declared in any disko config, so reinstalling NixOS can never wipe them.

## Operations

## A disk failed

There is no parity: files on that disk are gone, the other disks are intact.
The NAS still boots, but the pool stays offline while the dead disk is listed.

1. Remove its label from `disks` in [`storage.nix`](storage.nix), then
   `deploy --skip-checks .#nas`. The pool is back with the remaining disks.
2. Power off, swap the disk, then [add the new one](#add-a-data-disk).

## Add a data disk

1. Format it on the NAS (wipes the disk):

   ```bash
   lsblk -o NAME,SIZE,ID-LINK,LABEL   # find the new disk's ID-LINK
   dev=/dev/disk/by-id/<ID-LINK>
   echo 'type=linux' | sfdisk --label gpt --wipe always --wipe-partitions always $dev
   udevadm settle
   mkfs.ext4 -L disk2 -E root_owner=$(id -u dvcorreia):$(id -g dvcorreia) $dev-part1
   ```

2. Append `"disk2"` to `disks` in [`storage.nix`](storage.nix).
3. `deploy --skip-checks .#nas`. This remounts the pool, so it fails while the
   pool is in use.

New disk and no rush? Burn it in before step 1 (wipes it, takes days):

```bash
dev=/dev/disk/by-id/<ID-LINK>
systemd-run -u burnin badblocks -b 4096 -wv $dev   # result: journalctl -u burnin
smartctl -t long $dev                              # result: smartctl -a $dev
```

## Swap a working disk for a bigger one

1. [Add the new disk](#add-a-data-disk).
2. `rsync -aHAX --info=progress2 /mnt/<old>/ /mnt/<new>/`
3. Remove the old label from `disks`, deploy, pull the disk.

## Good to know

- Free space: `df -h /mnt/disk* /mnt/storage`. A disk with less than 200G free
  gets no new files (`minfreespace`). Once every disk is there, writes fail
  with "No space left on device": time to add a disk.
- Health: `smartctl -a /dev/disk/by-id/<ID-LINK>`.
- Each disk is plain ext4 and readable on any Linux machine:
  `mount /dev/disk/by-label/<label> /mnt/x`.
- Parity (SnapRAID) is not set up. When it is, the parity disk must be at least
  as large as the largest data disk.
