# Talented for Valanior

An **unofficial** Valanior adaptation of Jerry’s original Talented v2.4.6c-release, maintained by **Konferge**.

Built specifically for Valanior's custom four-tree talent system on the 3.3.5a client. It is not a replacement for Talented on stock Wrath or other custom realms.

## Install

1. Fully close the game.
2. Download the release ZIP from [Releases](https://github.com/Konferge426/Talented-for-Valanior/releases).
3. Back up/remove previous Talented and Talented_SpecTabs addon folders, but **keep your WTF saved variables**.
4. Extract both folders directly into `Interface/AddOns`.
5. Relaunch and enable both addons. Press N or the talent micro-button. Open Runes from Talented or use `/trunes`.

## Features

- Four talent trees per class, Valanior prerequisites, and a 61-point planner.
- **Actions → Import template**: paste a Valanior calculator talent URL. **Actions → Export template → Valanior** exports talents; rune plans are saved locally and are not included in calculator links.
- **Set as target** returns to the active editable spec. Current/target badges show how many points you have and need. Reset uses the native confirmation dialog; no automatic respec.
- Drag learned active talent spells to your bars; search spell names and tooltip effects across all four trees; use the **i** button for specialization details.
- Live rune collection, rune loadouts, search/filters, and rank-aware rune plans in templates. Template editing does not spend talents or send rune commands to the server.
- Log into each character once to scan their known runes. The template's **Collection** selector compares characters of the same class and realm individually.

## Compatibility and support

This is an early testing release; offline regression tests passed and some UI features have been checked in game. Full live coverage is still pending. Report problems with addon version, class/spec, the exact error and reproduction steps. Please do not post account names, saved-variable files, or credentials.

See [CHANGELOG.md](CHANGELOG.md) for the version history. Earlier local prototypes are summarized as development history rather than published as installable releases.

##Screenshots
<img width="705" height="543" alt="image" src="https://github.com/user-attachments/assets/2e812211-6594-42df-a283-a707ac53b51e" />
<img width="713" height="525" alt="image" src="https://github.com/user-attachments/assets/cdc05bcb-2789-4abb-8a34-82dee5491fbe" />
<img width="545" height="387" alt="image" src="https://github.com/user-attachments/assets/2d3e6da2-4e1e-4777-bd18-d7def3a6823d" />
<img width="537" height="385" alt="image" src="https://github.com/user-attachments/assets/f6e755cc-7dd3-415e-ba96-28ff6a737398" />
<img width="613" height="407" alt="image" src="https://github.com/user-attachments/assets/2bf271cd-c252-41d8-9b37-9b45b090afae" />
<img width="615" height="405" alt="image" src="https://github.com/user-attachments/assets/c1700f04-6b86-4c60-bfd5-76eaac5e6a11" />



## Credits and license

Original Talented: **Jerry**. Valanior adaptation: **Konferge**. This project is based directly on [original Talented v2.4.6c-release](https://www.wowace.com/projects/project-2386/files/441991), July 29, 2010, under the zlib/libpng license. The original archive SHA-256 is `721f04192e3db1c121cfcd52a73540664ac18b909a50131fd81d821546baf3b8`. Original library and texture files and notices are retained.

See [LICENSE](LICENSE) and [Talented/LICENSE.txt](Talented/LICENSE.txt). This is modified source, not an official Valanior or Blizzard product. Talent metadata is factual game identifiers, rank/position and prerequisite mappings; the rune UI reads the installed client's own catalogue at runtime. No client archives, saved variables or credentials are distributed.
