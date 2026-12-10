# Skyforest Skyport DJI Uploader - what it does

Decisions from the walkthrough with Johnny on 2026-12-10. Where something is a proposal that
has not been confirmed, or has not been tried, it says so.

## Purpose

An app on the DJI RC Plus 2 that gets a flight's original photos to Skyport without a
computer: copy them from the drone (or from a card in the controller), choose what goes, pack,
upload, and clean up. Flying is still done in DJI Pilot 2 with the route from Skyforest
Mission; this app flies nothing.

## Screens

Mock-ups: the design canvas "Skyforest Skyport DJI Uploader - mockups".

1. **Log in** - the same account as Skyport, with "keep me signed in". After the first login
   the app opens straight into the steps, also offline (Skyport's refresh token lasts 7 days).
2. **Choose flight** - customer, Mission Map, recipe, and the flight polygons (map and list).
3. **Fetch photos** - source, how many photos, progress with transfer speed.
4. **Review photos** - tick and untick photos in a list or by drawing a polygon on the map.
5. **Upload queue** - packed, uploading with transfer speed, confirmed by checksum.
6. **Settings**.
7. **Auto Uploader guide** - opens from the switch in the top bar.

The top bar is the same everywhere: the three pages, the Auto Uploader switch, drone state,
the sync button (online / syncing / offline / error, with the time of the last sync; tap to
sync) and Log out at the far right. Nothing else of Skyport is reachable.

## Rules

### Sources
- **The drone, over the radio link.** Slow; the drone must stay on.
- **External media** in the controller: an SD card in the slot or a card reader on USB. One
  source, one name, one flow. Its button is enabled only while media is detected, and a notice
  "External media detected" offers "Import photos". With both present the pilot chooses.
- From either source the photos keep the source's own sub-folders on the controller, one
  folder per flight above them. DJI starts a new folder when one is full, and file names can
  repeat between folders, so a file name alone is never an identity.

### Which photos belong to a flight
- By the photo's time and position against the flight polygons, with a margin (20 m default).
  The app proposes "N photos, polygon X in this Mission Map"; the pilot confirms or changes it.
- It compares against the polygon, not a flight log.

### Transfers
- Every transfer shows its speed.
- A fetch that is interrupted continues: finished photos are not fetched again.
- An upload that is interrupted continues by itself from where it stopped when the connection
  is back, also after the controller was off. A paused upload stays paused until the pilot
  continues it.

### The archive
- One archive per upload, written to a file on the controller's storage one photo at a time
  (never held in memory). Skyport's contract today is a single .7z archive, stored (not
  compressed), sent in parts.
- Continuing an upload needs the very same archive file, so it stays until the upload has
  succeeded.
- Proposal, not decided: delete the original photos once the archive is complete and checked,
  so a flight is on the controller once, not twice. The cost: the selection cannot change
  without packing again.

### A successful upload
- An upload counts as successful only when Skyport has confirmed that the checksum matches.
  That confirmation is the only thing that unlocks deletion.

### Deletion
Each upload owns a file list that is frozen when the upload is created: the photos in it, and
the photos fetched for it but deselected.

- **Move photos from the drone to the controller** (default on): a photo is deleted from the
  drone's card when it is on the controller and its checksum matches. Only fetched photos;
  the rest of the card is not touched.
- **Delete photos from the controller after a successful upload** (default on).
- **Delete photos that are not uploaded** (default off): the deselected photos of that same
  upload, at the same time.
- Clean-up only ever looks at the upload's own list. Photos that belong to no upload - a flight
  flown later, say - are never deleted by it.
- A photo on the list of another unfinished upload stays until that one has succeeded too.
- An interrupted, paused or removed upload deletes nothing.

These rules are `lib/cleanup_rules.dart`, with tests.

### Auto Uploader
A switch in the top bar. Switching it on opens a short guide:

1. Which photos: only inside the flown polygons, or everything on the card.
2. Which network: tick one or more Wi-Fi networks, and set how long the controller must have
   been connected to one of them without a break before an upload starts.
3. After the upload: the three deletion choices above.

With it on, a fetch goes straight to the queue without the review step.

## Open, not confirmed

- **Position before download.** DJI's file list has no position (see dji_bridge/README.md).
- **Checksum of the whole archive at Skyport.** Not seen in Skyport's API today. Each uploaded
  part does get a checksum from the storage that the app can probably compare with its own;
  a check of the whole file needs an addition to Skyport's API.
- **Reading external media** from an own app on the RC Plus 2, and the USB port as host for a
  card reader.
- **The controller's internal storage size**, which decides whether an archive fits when the
  only card slot holds the drone's card.
- **Building the archive while uploading**, with no archive file on disk.
