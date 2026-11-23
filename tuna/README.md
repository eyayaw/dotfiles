# Tuna

Config for [Tuna](https://tunaformac.com), a keyboard launcher, on a Mac whose Caps Lock is Hyper
(⌃⌥⇧⌘, from the Karabiner rule in this repo). Thirteen Hyper+letter chords each open a group of
one-key leaves that launch apps and drive Magnet, Shottr, CleanShot X, Things, Pastebot, and Alfred.

## Install

```sh
brew install --cask tuna
```

From the repo root, stow the package, which links `~/.config/tuna` to `tuna/.config/tuna`:

```sh
stow -t ~ tuna
```

In Tuna's Settings → General → Configuration, choose a custom folder and pick `~/.config/tuna`. Tuna
reads and writes `config.toml` through the link, so its edits land in the repo. Check both:

```sh
defaults read com.brnbw.Tuna ConfigSyncCustomFolderPath; readlink ~/.config/tuna
```

```
/Users/eyayaw/.config/tuna
../Developer/dotfiles/tuna/.config/tuna
```

Give Tuna Accessibility when it asks; the leaves that press keys need it. In Settings, turn on
Enable CLI and click Install CLI, which creates `~/.local/bin/tuna` for the commands below. The
leaves expect Magnet, Shottr, CleanShot X, Things, Pastebot (set up as in
[`../pastebot`](../pastebot/README.md)), Alfred, and the apps they open. Folder leaves name paths
under `/Users/eyayaw`, so the config assumes that home folder on every Mac.

## Example

`tuna run` runs one action on one subject, as a leaf does. Use it to try an action before a leaf
uses it, because in our tests `tuna config reload` accepted an action identifier that names no real
action:

```sh
tuna run --silent x tuna.common-actions/no-such-action; echo "exit $?"
```

```
Couldn't resolve tuna.common-actions/no-such-action to an item.
exit 2
```

A real action prints nothing and exits 0. CLI arguments take plain text, paths, and URLs; the
`text:` and `path:` prefixes belong only in the config and in `tuna://` URLs.

## Keymap

Hyper+J opens the launcher, Hyper+F enters Combo Mode, and Hyper+H enters Text Mode. Every other
Hyper+letter below opens its group; press the leaf key next. In Combo Mode, press the group key
first. Hyper+E, Hyper+I, and Hyper+P belong to Alfred, so a new group needs another letter. Combo
Mode reads keys by their U.S. position (`comboModeKeyboardLayoutBehavior = 'forceUS'`), and the
launcher switches to the U.S. input source (`launcherInputSourceIdentifier`), so keep the U.S.
layout enabled on every Mac.

| Hyper+ | Group | Leaves |
|---|---|---|
| B | Browse | a Amazon, g GitHub repos, h my website, i Inoreader, l Smart Links searches, m Gmail, n News pages, t Google Translate |
| C | CleanShot | a all-in-one, k area, f fullscreen, w window, s scrolling, o OCR, h history, v record, r restore closed, m more |
| G | Goto Folder | h home, j Developer, d Documents, l Downloads, p Projects, w Work, c career |
| K | Screenshot | Shottr: k area, a area then copy, edit, pin, save, or thumbnail, f fullscreen, w window, s scrolling, r repeat area, o OCR, m more; v records with macOS |
| L | LLMs | c ChatGPT, g ChatGPT Web, j Claude app, k Claude, n Gemini, l LM Studio, o Ollama, f AgentsView |
| M | Socials | b Bluesky, d Discord, e Mastodon, f Fedica, g Telegram, l LinkedIn, m Messages, r Reddit, s Signal, t Twitter, w WhatsApp, y YouTube |
| O | Open Apps | one key per app, such as e Zed, f Finder, j Rex Beta, l Zotero, s Safari, t Things |
| R | Tools | Alfred: f file search, k dictionary, n snippets; o macOS emoji picker |
| S | System | p play/pause, b and n tracks, m mute, t light/dark, l lock, d sleep displays, s sleep, r restart, q shut down, e empty Trash |
| T | Things | i Inbox, t Today, u Upcoming, a Anytime, p projects, n new to-do, s search, m more |
| V | Pastebot | v Quick Paste, o main window, f filter window, l paste with last filter, c Code Paste, u Unwrap PDF, d DOI Link, w Working Set, s stack |
| W | Window | Magnet: h, l, k, j halves; u, i, n, m quarters; d, f, g thirds; e, r, t two thirds; enter maximize, c center, z restore; y, o previous and next desktop (macOS ⌃←, ⌃→) |
| X | Misc | p pick color, s Shelf, t Text Mode |

The `b l` leaves name their Smart Link (`tuna.smart-links/<name>` in the config), so renaming a
Smart Link means changing its leaf too; the leaf Translate Clipboard uses the Smart Link named
Google Translate. That one, Scihub Clipboard, and DOI Clipboard build their URL from the clipboard
(`{{clipboard}}` in the template) instead of asking for a query.

## Editing the config

Tuna rewrites `config.toml` whenever a setting changes in Settings, so a change made there shows up
in `git diff`. Change nothing in Settings while you edit the file by hand, or Tuna writes over the
edit. Upgrades that changed the format (0.85, 0.103, and 0.104 in the
[changelog](https://tunaformac.com/changelog)) migrated the file and left old copies named
`config-*.toml` or `config.toml.backup-*` beside it, which `.gitignore` keeps out of the repo.

On reload, Tuna resets a section missing from `config.toml` to its default. Some settings never
reach the file, so set them on each Mac: Sources on/off, which the
[configuration](https://tunaformac.com/docs/configuration) docs keep out of `config.toml` on
purpose, and, in our tests, "Allow shell commands from tuna:// links", which stays in the
`com.brnbw.Tuna` defaults domain.

Each group's Hyper chord is a separate `[[hotkeys.custom]]` entry whose subject is
`tuna.combo-groups/<group key>`; change it with the group key, and add one with a new group. In our
tests, after `tuna config reload`, a hotkey for a newly added group failed with "is not a subject
item" until Tuna was quit and relaunched. To check, compare the `itemCount` of `tuna.combo-groups`
in `tuna _inspect dump` with the number of groups in `config.toml`, nested groups included.

`tuna.common-actions/send-global-keys`, Send Global Keys in the
[changelog](https://tunaformac.com/changelog) (0.49), presses a chord in the frontmost app. The docs
cover only the separate [Send Keys](https://tunaformac.com/docs/send-keys) action, which sends to
the current app or one you name, and its chord syntax: modifiers joined by `+`, ending with one key.
A Send Global Keys subject is `text:` plus such a chord, as in `text:ctrl+opt+left`;
`tuna run ctrl+opt+shift+c tuna.common-actions/send-global-keys` presses one from the command line.
In our tests the modifiers `ctrl`, `opt`, `cmd`, and `shift`, letters, and the keys `left`,
`return`, and `backspace` worked, and `fn` failed with "Unsupported modifier fn". macOS stores Move
left a space and Move right a space as ⌃ plus the fn flag (mask `8650752` in
`com.apple.symbolichotkeys`), so ⌃← from Send Global Keys does not switch desktops; `w y` and `w o`
run `osascript` to have System Events press the arrow key codes, which did. The leaves also use
`right`, `up`, `down`, and `space`, which are untested, so suspect those first when a leaf does
nothing.

Several groups work only while another app keeps the shortcut or keyword a leaf sends. Nothing
reports the break: the leaf runs and nothing happens.

| Leaves | Send or call | Breaks when |
|---|---|---|
| `w`, except `y` and `o` | Magnet's default shortcuts, ⌃⌥ plus a key | a shortcut changes in Magnet's settings |
| `w y`, `w o` | System Events key codes 123 and 124 with ⌃, for macOS's Move left a space and Move right a space | those are off in System Settings → Keyboard → Keyboard Shortcuts → Mission Control |
| `v` | the chords in [`../pastebot`](../pastebot/README.md#hotkeys) | a chord changes in Pastebot, or a re-imported filter has no chord yet |
| `r f`, `r k`, `r n` | Alfred's AppleScript `search` with its default keywords `open`, `define`, and `snip` | one of those keywords changes in Alfred |
| `r o` | ⌃⌘Space, macOS's shortcut for the emoji and symbols viewer | that shortcut changes |

A shell leaf (`run-text-as-shell-command`) that called `tuna run` hung Tuna in our tests, so run the
CLI only from a terminal.

In a hotkey, `carbonModifiers = 6912` is Hyper. Carbon key codes on the U.S. layout: a 0, s 1, d 2,
f 3, h 4, g 5, z 6, x 7, c 8, v 9, b 11, q 12, w 13, e 14, r 15, y 16, t 17, o 31, u 32, i 34, p 35,
l 37, j 38, k 40, n 45, m 46. Before giving up a Hyper letter as taken by the system, look for it in
`defaults export com.apple.symbolichotkeys -`, where Hyper is the modifier mask `1966080`.

`[[catalogs.globalScopes]]` with `scope.kind = 'none'` hides a catalog's items from search without
turning the source off, per the configuration docs; turn a source off only when no leaf uses it.

The official docs cover the rest: [configuration](https://tunaformac.com/docs/configuration),
[URL schemes](https://tunaformac.com/docs/url-schemes), [CLI](https://tunaformac.com/docs/tuna-cli),
and the [changelog](https://tunaformac.com/changelog). Checked against Tuna 0.113 on 2026-11-20.
