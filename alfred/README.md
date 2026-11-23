# Alfred

Setup notes for [Alfred 6](https://www.alfredapp.com), the launcher, with the Powerpack. Alfred
keeps its settings, workflows, and snippets in an `Alfred.alfredpreferences` bundle. The bundle
holds personal snippets and workflow API keys, so it stays out of this public repo.

## Install

```sh
brew install --cask alfred
```

Activate the Powerpack. Turn on Desktop & Documents Folders under iCloud Drive in System Settings,
so iCloud Drive syncs `~/Documents`. Then, in Alfred Preferences → Advanced, click Set preferences
folder… under Syncing and pick `~/Documents/Backups/alfred/alfred-preferences`. In Finder,
right-click the `Alfred.alfredpreferences` bundle in that folder and choose Keep Downloaded;
Alfred's Syncing docs require the files to stay local. In Preferences → General, click Request
Permissions… and grant Accessibility, which snippet expansion needs; macOS asks for Automation the
first time Alfred runs AppleScript or opens Terminal
([Permissions](https://www.alfredapp.com/help/getting-started/permissions/)). Check the folder:

```sh
defaults read com.runningwithcrayons.Alfred-Preferences syncfolder
```

```
~/Documents/Backups/alfred/alfred-preferences
```

Alfred's docs list what stays on each Mac rather than syncing: the main hotkey, Clipboard History,
snippet auto-expansion, Query History, the theme, and a few more
([Syncing](https://www.alfredapp.com/help/advanced/sync/)). Set those on every Mac. Keep one Alfred
version installed: in our tests Alfred 5 and 6 reported the same bundle ID,
`com.runningwithcrayons.Alfred`, so `tell application id` in the example below can reach either.

## Example

Other tools open Alfred with a query through AppleScript. The Tuna `r` group (Hyper+R; Hyper is Caps
Lock, see [`../tuna`](../tuna/README.md)) does this for `open`, `define`, and `snip`:

```sh
osascript -e 'tell application id "com.runningwithcrayons.Alfred" to search "define "'
```

The command prints nothing; Alfred opens with `define ` typed.

## Configuration

⌘Space opens Alfred. Spotlight's own ⌘Space is turned off in System Settings → Keyboard → Keyboard
Shortcuts. Alfred has three Hyper hotkeys, on letters Tuna leaves free: Hyper+I opens Universal
Actions on the selected text or files, Hyper+E the snippet viewer, and Hyper+P the Project Picker.
In the results, ⇥ opens Universal Actions instead of Alfred's default →; the
[cheatsheet](https://www.alfredapp.com/help/getting-started/cheatsheet/) lists the other keys.

When nothing matches, Alfred offers web searches in this order: DuckDuckGo, Google, GitHub,
Wikipedia, YouTube, Amazon. The custom searches are `ghw` (GitHub, also the third fallback), `doi`
(doi.org), `cran` (a CRAN package page), `scholar` (Google Scholar), `kagi`, `bookmatch`
(bookmatch.nl), `grep` (grep.app), and `scihub`.

Query History is on, kept on disk for 3 months (Preferences → Features → Query History). Alfred's
Clipboard History is on, but Pastebot is the main clipboard history (see
[`../pastebot`](../pastebot/README.md)). Alfred's viewer, `clip`, shows 30 items and ignores
Bitwarden on top of Alfred's default list of password apps. Snippets expand as you type; the
collections come from [`../snippets`](../snippets/README.md), whose build writes them into the
bundle.

## Workflows

Two workflows are custom. Project Picker (Hyper+P, or `proj`) lists the folders directly under
`~/Developer`, `~/Documents/sciebo`, `~/Documents/sciebo/dissertation`, `~/Documents/Work`, and
`~/Documents/Projects`, most recently modified first: ↩ opens one in Zed, ⌘↩ in Positron, ⌥↩ in
Terminal, and ⌃↩ reveals it in Finder. Render Quarto and Typst is a file action on `.qmd` and `.typ`
files: select the file, press Hyper+I, and choose Render with Quarto or Typst. It runs
`quarto render` or `typst compile` and shows a notification with the result or the first output line
that mentions an error.

Both live only in the synced bundle; edit them in Preferences → Workflows. Their scripts run in zsh
without your startup files (`--no-rcs`), and in our tests with Alfred's own `PATH`,
`/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin`. So Project Picker needs `jq` from
Homebrew, and Render needs `typst` from Homebrew and `quarto`, whose installer links it into
`/usr/local/bin`; a tool installed anywhere else is not found.

Project Picker's folder list sits at the top of its Script Filter's script, and the filter sets
`skipknowledge` so Alfred keeps that order instead of learning from your picks. Render's file action
matches `dyn.ah62d4rv4ge81c5pe` and `dyn.ah62d4rv4ge81k8pu`, the dynamic types macOS gives `.qmd`
and `.typ` when no app declares them; if `mdls -name kMDItemContentType` on such a file shows
another type, add it to the action's file types. The Open File actions name `/Applications/Zed.app`
and `/Applications/Positron.app`, so update them if either app moves.

These workflows come from the [Alfred Gallery](https://alfred.app), and Preferences → Workflows
updates them (right-click, Update from the Alfred Gallery):

| Workflow | Keywords |
|---|---|
| 1Password | `1p` |
| Alfred Gallery | `gallery` |
| Axe Processes | `axe` |
| Brain Outsourcing | `chat` |
| Chromium Bookmarks and History Search (history of Chrome, Arc, and Helium; Chrome bookmarks) | `bh`, `bm` |
| Epoch Converter | `ts` |
| GitFred | `gh`, `gmy`, `ghi`, `gpr`, `ghn` |
| Homebrew | `bi`, `bu` |
| Memory Pairs | `memory` |
| Movie and TV Show Search | `movie`, `tv` |
| Paper Formats | `paperiso`, `paperna`, `paperjis`, `paperansi`, `paperarch` |
| Read the Friendly Manual | `man` |
| Screenshots | `screenshots`, `clipimg`, `imgur` |
| Search ALL the docs! | `r`, `py`, `pd`, `np`, `duckdb`, `typst`, `latex`, `git`, `homebrew`, `zsh`, `man`, `pandoc`, `tldr`, and 16 more |
| Search Alfred Workflows | `alf` |
| Text Transformer | `transform` |
| Thumbnail Navigation | `nav`, `fnav` |
| TinyPNG | `tinypng` |
| Unit Converter | `conv` |
| Wayback When | `wayback` |
| ZotHero | `zot` |

Two come from outside the Gallery and update by hand: Search Raindrop.io, where `rd` searches your
bookmarks and `ra` adds one, and Python Online Resources, with `pydoc`, `pypi`, and eleven more
keywords. Before adding a workflow, type `?` and its keyword in Alfred to see what already uses it;
Alfred lists both workflows when two share a keyword, as with `man` under Limits. Each workflow's
settings live in its Configure Workflow sheet and sync with the bundle. GitFred reads its GitHub
token from `gh auth token`, so run `gh auth login` on each Mac; it includes private repos and looks
for clones in `~/Developer`. 1Password needs the
[1Password CLI](https://1password.com/downloads/command-line/) installed and Preferences → Developer
→ Connect with 1Password CLI turned on in the 1Password app.

## Limits

`man` opens both Read the Friendly Manual, which shows this Mac's man pages, and Search ALL the
docs!, which searches mankier.com. Search ALL the docs! hard-codes its `man`, while Read the
Friendly Manual's keyword is set in its configuration, so change it there to free `man` for one of
them. Search Raindrop.io has no configuration, so its keyword `rd` is set in its `info.plist` to
leave `r` for the R docs; set it again after updating the workflow.

Brain Outsourcing and TinyPNG keep their API keys in the workflow's `prefs.plist` inside the synced
bundle, in plain text. In our tests Alfred recreated `remote/`, the Alfred Remote pages, inside the
bundle at launch, so deleting it does nothing.

Alfred's docs do not cover editing the bundle by hand. In our tests an edit to a feature's
`prefs.plist` made with Alfred quit survived the relaunch. Key names come from
`Contents/Frameworks/Alfred Framework.framework/Versions/A/Resources/Alfred Preferences Defaults.plist`
inside the app. The Universal Actions hotkey is `finderSelectionHotkey` in
`preferences/features/filesearch/actions/prefs.plist`, a name that never mentions Universal Actions.

Checked against Alfred 6.0.2 on 2026-11-21.
