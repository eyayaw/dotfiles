# Pastebot

Custom filters and the pastebin setup for [Pastebot 3](https://tapbots.com/pastebot/), the clipboard
manager, driven from the Tuna `v` group (Hyper+V). Pastebot syncs two stores through iCloud,
Clippings and Filters (Settings → Sync). Hotkeys live in each Mac's own preferences.

## Install

```sh
brew install --cask pastebot
```

Open Pastebot and give it Accessibility when it asks; it needs that to paste. Then, on the first Mac
only:

1. Delete these 17 of the 37 bundled filters, which Help → Restore Default Filters would bring
   back (`Pastebot.app/Contents/Resources/DefaultFilters.plist` lists them): Clean Paste, Convert
   to Plain Text, Convert to Smart Punctuation, Convert to Straight Punctuation, Convert to
   Uppercase, Trim Whitespace, Convert Text Smileys to Emoji, Emoji Remover, Base64 Encode, Hex
   Encode, Hex Decode, HTML Entity Encode, HTML Entity Decode, To camelCase, Markdown to HTML,
   Create List, and Wrap in Paragraph Tags.
2. From this directory, import the files in `filters/` one at a time, with
   `open "filters/Code Paste.pastebotfilter"` and so on, and pick the filterbin the Filters table
   names. In our tests, opening several at once queued their import sheets, and an answer could
   land on the wrong sheet.

On every Mac, build any smart pastebin or Working Set missing from the sidebar, as in the Smart
pastebins section, and set the chords in the Hotkeys section.

## Example

Pastebot ships a CLI, which runs any filter on text; the lookup below uses `jq`:

```sh
pastebot=/Applications/Pastebot.app/Contents/Helpers/pastebot-tool
id=$($pastebot list-filters | jq -r '.[] | select(.name == "DOI Link") | .id')
$pastebot apply-filter --filter-id "$id" --text 'Smith (2020), doi:10.1257/aer.20190120.'
```

```
https://doi.org/10.1257/aer.20190120
```

## Filters

| Filter | Filterbin | Does |
|---|---|---|
| Code Paste | Developer | plain text, straight quotes, `--` for an em or en dash, `...` for an ellipsis, plain spaces for non-breaking and thin ones, no zero-width characters or trailing whitespace |
| Strip Shell Prompts | Developer | drops leading `$`, `%`, `>`, `❯`, `›` prompts |
| Code Fence | Developer | wraps the text in a Markdown code fence |
| Lines to R Vector | Developer | one item per line, trimmed, blank lines skipped → `c("a", "b")` |
| Lines to Python List | Developer | one item per line, trimmed, blank lines skipped → `["a", "b"]` |
| TSV to Markdown Table | Developer | spreadsheet rows → Markdown table; the first non-blank row is the header, `\|` is escaped, blank rows are dropped |
| Unwrap PDF | Text & Writing | joins layout line breaks and lowercase words hyphenated across them, keeps paragraphs |
| DOI Link | Web & Markdown | each distinct DOI in the text → `https://doi.org/…`, one per line; text without one pastes unchanged |

The files in `filters/` are the copies to keep current. To change a filter, edit it in Pastebot and
export it over its file with File → Export Filter…; the filter keeps its ID, so its chord keeps
working. To load a file changed outside Pastebot, delete the filter, import the file, and set its
chord again in Settings → Shortcuts on every Mac: in our tests an import gave the filter a new ID,
and Pastebot stores each chord under the filter's ID, in the `FilterHotKeyDictionary` key of the
`com.tapbots.Pastebot3Mac` defaults.

## Smart pastebins

Build each one with File → New Smart Pastebin and set it to match any of its conditions. To change
one's rules, color, or icon later, right-click it and choose Show Pastebin Info.

| Name | Conditions |
|---|---|
| Links | Text matches regex `https?://[^[:space:]]+[[:space:]]*` |
| Images | Clipping Type is Image; Clipping Type is Animated GIF |
| Files | Clipping Type is File |
| DOIs & Papers | Text matches regex `(?s)(.*[^0-9A-Za-z])?10[.][0-9]{4,9}/[^[:space:]]+.*`; Text contains `arxiv.org`, `ssrn.com`, or `doi.org`, one condition each |
| Terminal | Source App is Rex, Rex Beta, Ghostty, or Terminal, one condition each |
| Secrets Sweep | Text matches regex `(?s)(.*[^A-Za-z0-9])?(sk-[A-Za-z0-9_-]{20,}\|gh[pousr]_[A-Za-z0-9]{36}\|github_pat_\|xox[abprs]-\|AKIA[0-9A-Z]{16}\|-----BEGIN [A-Z ]*PRIVATE KEY).*` |

In the regexes, type each `|` without the backslash that the table needs. Review Secrets Sweep
weekly and delete what it finds from History.

Create one custom pastebin, Working Set, with File → New Pastebin. It holds the current project's
material; clear it when the project ends. Pastebot stores its ⌃⌥⇧W chord under the pastebin's ID
(`ShowClipboardHotKey:<id>` in the defaults), so a rebuilt Working Set needs the chord set again.

## Hotkeys

Set these chords in Settings → Shortcuts. The Tuna `v` group presses every one except Paste from
Stack, so a chord changed here breaks its Tuna leaf.

| Function | Chord |
|---|---|
| Quick Paste | ⇧⌘V |
| Enable/Disable Stack, Paste from Stack | ⌃⌘C, ⌃⌘V |
| Open Main Window | ⌃⌥⇧O |
| Open Filter Window | ⌃⌥⇧F |
| Paste with Last Filter | ⌃⌥⇧L |
| Code Paste filter | ⌃⌥⇧C |
| Unwrap PDF filter | ⌃⌥⇧U |
| DOI Link filter | ⌃⌥⇧D |
| Working Set pastebin | ⌃⌥⇧W |

## Limits

Pastebot does not document its regex conditions. In our tests a "matches regex" condition had to
match the whole clipping, and it ignored case. It also read an uppercase escape as its lowercase
form, so `\S` matched whitespace and `\D` digits; write `[^[:space:]]` and `[^0-9]` instead. `\d`
and `\.` worked as usual. Add `(?s).*` before and `.*` after to find a pattern anywhere in the text;
start with `(?s)(.*[^A-Za-z0-9])?` instead when the pattern must begin a word.

In Settings → General, under Quick Paste Menu, Show Smart Pastebins shows or hides every smart
pastebin in Quick Paste at once. In our tests neither Settings nor Show Pastebin Info could hide a
single one.

The script steps call `/usr/bin/perl` or `/usr/bin/awk`, which ship with macOS, so the filters need
nothing installed. Apple has said future macOS versions won't include scripting runtimes such as
Perl by default
([macOS 10.15 release notes](https://developer.apple.com/documentation/macos-release-notes/macos-catalina-10_15-release-notes));
if `/usr/bin/perl` goes, point the four Perl filters at Homebrew's `perl`. In our tests Pastebot's
straight-quotes step turned `—` into `---` and `–` into `--`, so Code Paste maps `—` to `--` in a
step before it.

Unwrap PDF cannot tell a line-end hyphen from a compound's own hyphen, so `well-` at the end of a
line followed by `known` becomes `wellknown`. TSV to Markdown Table splits on every tab and line
break, so a spreadsheet cell that holds either becomes extra columns or rows.

`pastebot-tool get-pastebins` reports each pastebin's kind and clipping count, which is the quick
way to check a smart pastebin's rules; in our tests it showed a change made in the app a few seconds
late.

Checked against Pastebot 3.2 on 2026-11-21.
