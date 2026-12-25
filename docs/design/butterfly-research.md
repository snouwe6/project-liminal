# Pond / Butterfly research findings (working notes, 20 Dec 2026)

## About these notes
Research notes from a study of Butterfly and Pond (site, repos, papers, reviews), read from source code rather than a running machine. They feed `backlog.md`. The finished, illustrated report is `report/index.html`.

## Company
- Butterfly Interaction, Inc. "a design & engineering institution enabling the evolution of software". Delaware, inc. 30 Oct 2025; registered in California 20 Jan 2026; San Francisco on certificate. CEO Taha Hossain, CTO Ammar Hossain (SOURCE: shim-review README, their own filing). Taha previously founded Daybreak Studio, Toronto (launchvideo.com, LinkedIn via search). Don't state they're related; unverified.
- Projects: Pond, VAUR. GitHub org created 10 Sep 2026, 7 public repos, 326 followers.
- Windows installer source NOT public. Title font Pond Gramercy proprietary, licensed from ABC Dinamo (Gramercy by Robert Janes; italic draws on Schneidler's Amalthea 1956). Onest: Dmitri Voloshin et al, made for Moldova, OFL. Clock: Advent Pro. Mono: IBM Plex Mono.

## Repos (20 Dec 2026)
- pond-interface QML, 228 stars, 32 forks, 29 open issues+PRs, BSD-3; 259 commits from 14 Sep (amarsbar 213 + Ammar Hossain 39, which look like the same person's two git names: GitHub amarsbar profile name = Ammar Hossain). ~17,200 lines QML, 166 qml files.
- package-manager (pm) Rust BSD-3, 80 commits from 17 Aug. Catalog 4,126 apps: 3,201 flatpak, 902 pacman, 23 vaur. Vendors Meilisearch's milli for search. Launcher extension.
- iso-installer QML/Python, 111 commits from 8 Oct. ISO holds only installer; downloads rootfs while user fills forms. README: could reach ~10 s final install. 
- pond-pkgbuilds: 7,571 commits inherited from CachyOS since 2021; Butterfly ~215. Kernel linux-pond(+lts) from linux-cachyos; pond-system-optimizations = CachyOS-Settings renamed with branding files stripped. Bot opens sync PRs.
- vicinae fork GPL-3 = launcher. They REMOVED things: file search, snippets, onboarding, stored filter prefs.
- shim-review fork: Secure Boot application. vaur: data.
- shim-review quote: "Roughly half of the attempted installs fail to get past that stage" (disabling Secure Boot); "brings in many non-technical users". TPM-backed FDE planned.

## Minimalism, how
- ISO ~1.3 GiB, installed ~4.5 GiB, 1 GiB RAM min (Butterfly's claims). Omarchy 4.6.1 x86 ISO 6.43 GB (offline installer, so not like for like).
- No browser, no text editor preinstalled (Starry Hope). Ships kitty, Nautilus, fish, Flatpak, Nix, paru, ufw, snapper.
- One surface: 156 px sidebar (48 collapsed), 10 px margin, 6 px gaps; cards exist only when relevant (media, installs, keyboard, brightness, screenshot). Launcher, 4 settings tiles. Niri does windowing.
- GRUB 10MB -> 1MB, saves ~2 s boot (their claim). Kernel: Clang ThinLTO -O3, EEVDF, 1000Hz, zram zstd, BFQ for HDD.
- 5 themes, all override one Unthemed token file; Daylight default. 14 backgrounds incl. museum paintings (Cleveland Museum of Art, Birmingham Museums Trust, Boston Public Library).

## Design language (from code)
- Type: Gramercy serif titles, Onest UI 13px (66 uses) 15 (29) 20 (13) 11 (6); Advent Pro 39px clock, -1.17 tracking.
- Colours: lavender #CBA6F7 (accent), lime #CBE25B / #CEF058, orange #FF9F67, pink #E99FFF, yellow #FFE51D, error #F3798C/#FA6D80; toggle on #B0FF4F on #0C3723, off #FB9B89; charcoal #1D1D1D. Site: home #E1EBF7, docs #F0EDDF, company page cream + art-nouveau line lilies, VAUR satellite dish/hexagons. Website uses SAME tokens (--lavender #cba6f7, --lime #cef058, --pond #cbe25b) and fonts.
- Panels: 316 wide, radius 16, rows 44 high radius 12; five stacked shadows; gradient + border that fades to nothing at the bottom edge. Close button hangs off the corner.
- Motion: hover 120ms OutCubic; Motion 300ms [0.2,0,0,1]; page 350ms [0.19,1,0.22,1] (expo-out). niri springs all damping 1.0 (no bounce). Collapse is staged: width first 0-0.56, height after. Pages push as cards behind cards (CardStack), state kept alive.
- Daylight wallpaper: live sky, 12 time anchors x 6 bands, hex -> Oklab, shape-preserving cubic interpolation, chroma clamp, interleaved-gradient-noise dither; updates every 30 s. Fixed sunrise 6.5/sunset 18.5 defaults (no location).
- Wallpaper dimmed by left-side scrim 40% -> 0 across 788/1728 of width for translucent themes.
- Lock screen: cross of small squares fills with plant/leaf/lily glyphs as you type.
- Minimap: row per workspace, icon per window, 3 columns, drag to rearrange; averages each icon's colour. Agent markers: kitty reports OSC 7501 program status -> purple working, orange unread/attention, lime read; hand-drawn loaders at 500ms/frame.
- Screenshot thumbnail bottom left of sidebar, draggable into apps (macOS-like). Bug #1: drag fails into sandboxed Flatpaks.
- Figma file named "-v3--OS" in PR #12.

## Weak spots (verified by reading code; not run on a machine)
- No reduced-motion handling anywhere (grep reduce motion/prefers/enable-animations = 0). 131 Accessible lines in 33 files, so screen-reader labels are taken seriously.
- 22 distinct literal animation durations; radii 1..32 incl 18.457, 14.38; ~60 hard-coded hexes outside themes. Accent doesn't follow theme.
- Focused window not highlighted in minimap (PR #11 open).
- Screen edge: clock card & bottom controls begin at x=10 and hit areas fill only the card, so throwing the pointer at the left edge misses; the minimap rows DO extend to the edge on purpose (comment in Map.qml).
- Contrast MEASURED by me, modelling scrim + 12% black card on 16:10 crop, worst block behind sidebar, no blur beyond 12px avg: white text 3.5:1 (Coniston), 4.3 Huacachina, 4.4 Babbling Waters and Sean Pierce; other ten >= 4.9. 70%-opacity white falls under 4.5 on 10 of 14 wallpapers (2.6 at worst), Patrick Shaun borderline 4.5. WCAG body min 4.5. Estimate, real blur lowers extremes.
- NO downloads awareness: grep "download" finds only network rate. Open asks: night mode #37, notification sound #25/#60, themed polkit #40, sidebar position #26, fingerprint #36/#57, fullscreen reveal #22, unified sliders #7, i18n #4.
- Windows installer can't be uninstalled from Windows Apps list (note.com/distro_nanakey, 7 Nov).

## VAUR (16 Dec 2026)
139,000 packages analysed, 751 removed. GPT-6.3 Astra first pass scores 1-10, >2 goes to Claude Mythos 5.2, maintainers approve risky ones. 0.63% false positives on control set, all known malicious samples caught (their claims). ~10x faster lookups. Can lag AUR by up to a day.

## Reception
- Teaser July 2026; public 27 Oct 2026; ~248K views, 3.5K likes on X. Replies: "this launch made linux fun again" (rowan); "Hm was hoping it would have the same aesthetics as your graphics... No longer interested." (loamyclay). USE THIS: the gap between site drama and OS restraint.
- It's FOSS first look 2 Nov (Sourav Rudra): came for looks, stayed for tiling; likened to Bazzite/Omarchy/Nobara potential.
- Starry Hope 1 Nov (Jim Mendenhall) best technical review. Two cogitoliminal "reviews" claim local AI model in shell: contradicts source, ignore.

## Timeline Pond
PaperWM -> niri 2023 (Ivan Molodetskikh) | 30 Oct 2025 incorporated | 17 Aug 2026 first pm commit | 14 Sep first interface commit (lock screen assets) | 16 Sep sidebar | 8 Oct iso-installer | 20 Oct ISO | 27 Oct public | 16 Nov themes + curated backgrounds | 15-18 Nov/Dec shim application | 3 Dec "More (quality of) Life" v0.3: keybinds, per-app mixer, multi-monitor minimap, uninstall | 16 Dec VAUR.

## macOS: the Downloads trick (VERIFIED in Chromium main source)
chrome/browser/download/download_status_updater_mac.mm: creates NSProgress kind File, operation Downloading, fileURL, publish(); sets total/completed/throughput/ETA; cancellationHandler because Finder shows an (X) on the icon in icon view; at completion posts distributed notification "com.apple.DownloadFileFinished" with the path, comment "Bounce the dock icon."; then noteFileSystemChanged. Apple docs: Progress.publish() "for other processes to observe it", macOS 10.9+. Firefox DownloadPlatform.cpp line 193 also posts com.apple.DownloadFileFinished. The notification is undocumented by Apple; bounces only for files inside ~/Downloads (13bold.com).
Lesson: browser and Dock don't know each other; they meet at the FILE.
Linux: download_status_updater_linux.cc: "Only implemented on Unity for now."; returns early unless desktop is Unity or KDE, needs libunity. So on niri Chrome says nothing. Firefox Linux adds finished downloads to GtkRecentManager (DownloadPlatform.cpp 142-156), so ~/.local/share/recently-used.xbel has them.
Pond fix idea: watch ~/Downloads (inotify) for .crdownload/.part; on rename -> same sidebar card as installs; total size unknown so show bytes, or listen to com.canonical.Unity.LauncherEntry for apps that emit it. Card draggable like screenshot thumbnail.

## macOS now
Tahoe (26, Sep 2025) Liquid Glass. macOS 27 Golden Gate released 14 Sep 2026; current 27.2.1; Apple silicon only. Apple walked back: uniform corner radius, edge-to-edge sidebars, coloured sidebar icons for active app only, clear-to-tinted slider, uniform toolbar (Cult of Mac 9 Jun 2026, quoting Shubham Kedia). NN/g criticism only secondhand: mark as such or skip.
History sources: Dock from NeXTSTEP (1988 0.8 / 1989 1.0, sources differ); Aqua shown 5 Jan 2000; Stacks + Downloads folder Leopard 2007.

## Papers (DOIs checked on Crossref)
- Fitts 1954 10.1037/h0055392; Walker & Smelcer 1990 10.1145/97243.97277 (edge "impermeability", via TidBITS 1992)
- McGuffin & Balakrishnan 2002 10.1145/503376.503388: final size governs, even if expansion begins after 90% of movement (abstract read). Cites Apple Dock.
- Bly & Rosenberg 1986 10.1145/22339.22356: tiled faster for some tasks/users
- Henderson & Card 1986 Rooms 10.1145/24054.24056
- Cockburn, Karlson, Bederson 2009 10.1145/1456650.1456652; Hornbaek, Bederson, Plaisant 2002 10.1145/586081.586086: users preferred overview despite slower performance (p. in review text read)
- Scarr, Cockburn, Gutwin 2013 10.1561/1100000046; Robertson et al 1998 Data Mountain 10.1145/288392.288596
- Halo 2003 10.1145/642611.642695; Wedge 2008 10.1145/1357054.1357179 (off-screen cues; relevant to niri strip)
- Chang & Ungar 1993 10.1145/168642.168647: solidity, exaggeration, reinforcement
- Harrison & Vicente 1996 10.1145/238386.238583: regular fonts: 0% and 50% transparency equal, worse from 75%; outlined "anti-interference" font resists at 75%+ (read)
- Tuch et al 2012 10.1016/j.ijhcs.2012.06.003: low complexity + high prototypicality most appealing, within 17-50 ms (read)
- Lavie & Tractinsky 2004 10.1016/j.ijhcs.2003.09.002 classical vs expressive aesthetics
- Kurosu & Kashimura 1995 10.1145/223355.223680; Tractinsky 1997 10.1145/258549.258626 (r=.59)
- Bar & Neta 2006 10.1111/j.1467-9280.2006.01759.x curves; Reber et al 2004 10.1207/s15327957pspr0804_3 fluency; Shneiderman 1983 10.1109/MC.1983.1654471
- niri design principles: new window never resizes others; focused window never moves by itself; actions apply immediately (github.com/niri-wm/niri wiki)

## Proposal shortlist
1 Download card (file as meeting point) 2 edge-to-edge hit areas 3 adaptive card tint from wallpaper luminance, ~55% fill where needed 4 focused-window ring + off-screen hint in minimap 5 theme reaches accent, kitty, GTK, cursor 6 bring the website's ink/lime/botanical character inside (empty states, loaders, tiles) 7 motion + radius tokens, reduced motion 8 sky uses real sunrise.

## Dotfiles and interaction pass (added 20 Dec, user asked)
- Shipped via /etc/skel: ~/.config/niri/config.kdl + cfg/*.kdl (user-owned) while ~/.config/niri/shell is a SYMLINK to /usr/share (updates with package). Good design: updates never overwrite edits.
- niri: all springs damping 1.0; ONLY bounce is the config error/reload notification (0.6). window open 200ms ease-out-quad, close 200 ease-out-cubic, workspace switch stiffness 1000. Hot corners off. dnd-edge-view-scroll max-speed 0 (dragging to the edge never scrolls strip). prefer-no-csd. Mouse flat accel -0.5, numlock on, touchpad natural scroll. Ctrl+Alt+Del = quit whole session (comment "Also quits Niri"), while Mod+Shift+S is commented as familiar for Windows users. Mod+wheel workspaces; Mod+Tab previous workspace; Mod+O overview; Mod+W tabbed column.
- Default gamut: kitty theme hexes are Kanagawa (#1f1f28/#dcd7ba), opacity .70, unrelated to Pond tokens; GTK stock Adwaita dark; cursor capitaine.
- fastfetch greeting: kitty-image butterfly + custom font fastfetch-flowers.ttf so colour swatches are 8 flowers.
- fish repo (github.com/amarsbar/pond-fish-config, fork of CachyOS): typing `apt` prints lime #CBE25B bordered box pointing to launcher/pm, then runs pm with your args.
- Hover: calendar etc: entry instant, only exits animate (comment in calendar/Card.qml). HoverAnimation 120ms. Power buttons: colour at once, label after 60ms, reveal 32ms in / 180ms out. Play controls drop on press. Progress never animates with elapsed time.
- Minimap drag: opens niri overview and moves the REAL window every 32ms preview; Esc cancels; snaps 110ms. Sidebar fold 300ms, width 0-.56 then height.
- Idle: screen fades to black over 5s; any input cancels. Lock exit: 4 steps of 170ms.
- Ammar's earlier public repos: bubbles-dots (Apr 2026, Hyprland+Quickshell rice), rice-cooker (May 2026, visual ricing tool), forks of CachyOS niri noctalia.
- rice-cooker (236 commits, 17 Apr-21 May 2026; github.com/amarsbar/rice-cooker; AUR; policy id so.butterfly.ricecooker): visual toy for trying/reverting other people's Quickshell rices live. Has sounds for move/apply/revert, an ANTENNA that extends while content downloads (!! they already designed a lovely download indicator), 3 themes. bubbles-dots: own Hyprland rice, 7 commits, Apr 17-20, same 300ms habit, pill clock.
- STATUS: report/index.html drafted (hero, all sections, mock). Adding "How it behaves" section + feel demos + corrections (one bounce exists: config error), then publish.
- STATUS 2: interaction section, demos, antenna proposal added; visuals verified on desktop light+dark. Remaining: mobile check, publish via publish_files (report/index.html + 4 jpg + rice-cooker.png), final answer.
