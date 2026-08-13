# SpectacleHttpUpload

Quick and dirty script for uploading a passed file to an HTTP endpoint similar to ShareX's "upload to host" functionality to aid in my use of CachyOS's Spectacle screenshot tool.

## Setup

1. **Configure the endpoint.** Copy `.env.example` to `.env` and fill it in:

   ```sh
   cp .env.example .env
   ```

   - `UPLOAD_URL` — the full URL to POST the file to.
   - `CUSTOM_FIELD_NAME` / `CUSTOM_FIELD_VALUE` — a required form field sent alongside the file (e.g. an API key field).
   - `CUSTOM_FIELD2_NAME` / `CUSTOM_FIELD2_VALUE` — an optional second form field. Leave both commented out to omit it.

   `.env` is gitignored since it holds secrets.

2. **Make the script executable** (already the case if you cloned this repo, but just in case):

   ```sh
   chmod +x upload.sh
   ```

3. **Try it out:**

   ```sh
   ./upload.sh /path/to/some/image.png
   ```

   On success it copies the returned URL to your clipboard (via `wl-copy`, falling back to `xclip` or `xsel`), shows a desktop notification, and prints the URL. Install `wl-clipboard` (or `xclip`/`xsel` on X11) if you want clipboard support:

   ```sh
   sudo pacman -S wl-clipboard
   ```

## Registering as a Spectacle export target

Spectacle's Export menu lists installed applications that declare support for image (or, here, video) MIME types via a standard XDG `.desktop` file. To add this script to that list:

1. Copy `spectacle-http-upload.desktop` into your user applications directory and fix up the `Exec` path to point at your actual clone location:

   ```sh
   install -Dm644 spectacle-http-upload.desktop ~/.local/share/applications/spectacle-http-upload.desktop
   sed -i "s#/path/to/SpectacleHttpUpload#$(pwd)#" ~/.local/share/applications/spectacle-http-upload.desktop
   ```

2. Refresh the desktop file cache so KDE picks it up immediately, instead of waiting for its next periodic rescan:

   ```sh
   update-desktop-database ~/.local/share/applications
   kbuildsycoca6 --noincremental   # or kbuildsycoca5 on Plasma 5
   ```

3. Restart Spectacle if it was already open. The entry should now show up as **"HTTP Upload"** in Export → Open With.

If you move or rename the clone afterwards, re-run step 1's `sed` command (or edit the `Exec=` line by hand) and repeat step 2.
