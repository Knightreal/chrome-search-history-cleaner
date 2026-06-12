# Chrome search history cleaner

This helper removes only Chrome address-bar search terms:

- Deletes all rows from `History.keyword_search_terms`.
- Deletes only `SEARCH_HISTORY` rows (`type = 7`) from `Shortcuts.omni_box_shortcuts`.
- Does not delete rows from `History.urls` or `History.visits`.
- Does not delete ordinary URL shortcuts.

It checks once per second and starts automatically when the current Windows
user signs in. Chrome normally locks these databases while running, so cleanup
is applied immediately after Chrome fully exits and is visible on the next
launch.

## Disable

Run `uninstall.ps1`. The cleaner will stop within a few seconds and will no
longer start automatically.

## Limitations

Chrome does not provide an official API for deleting only search-term history.
This helper uses Chrome's local SQLite schema. It intentionally performs only
the two narrowly scoped SQL deletions above. If Chrome changes those table
names, the helper will fail closed and leave all data untouched.
