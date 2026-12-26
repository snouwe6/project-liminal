# Decisions that hold today

What, and why. When one changes, the entry is replaced; the history is in git.

| Decision | Why |
|---|---|
| **Arch with CachyOS's kernel and AVX2 packages, systemd** | The newest software, built for the processor it runs on. systemd is what every source we learn from uses. |
| **Always today's packages, handed out only after the tests** | CachyOS keeps no old packages, so a fixed day can't be rebuilt. The tested image and its list of packages take that place. |
| **One finished image** | Written in one go, it takes a minute where installing packages one by one takes many (Omarchy). Every machine gets what was tested. |
| **The installer writes one partition, a folder on the boot partition and one line in the boot menu** | Other systems on the drive stay safe. No unattended mode: an ISO that erases without asking is one mistake away from doing it. |
| **Umbriel** | Windows in scrolling columns, workspaces and gestures that follow the fingers, and it reports where every window is. |
| **Our own shell in Quickshell, grown from Pond's** | Pond's sidebar is calm and good; it shows little about what is going on. BSD-3, the licence stays with the code. Its font is not free and is replaced. |
| **Clear glass, not frosted** | The owner's choice, and it lets the picture be the event. The shell draws the wallpaper, so a card can bend it at the rim and take away only the light that text needs. |
| **Notch and sidebar are one program** | They hand things to each other and move together, which two programs can't do well. An earlier notch in Rust is the example for how it behaves. |
| **Our own launcher, in the same shell** | One field; results once you type. The compact view of Vicinae is the example. |
| **The boot partition is shared** | The kernel lives on the system partition and is copied into our folder there after each change: copy first, rename after. |
| **Closed programs are not in the image** | We may not hand them out. The installer offers them and fetches them from their makers. |
| **No drive encryption by default** | The owner's choice. It can become an option in the installer. |
| **GPL-3.0** | It lets us learn from and take over code from Ryoku and CachyOS. |
