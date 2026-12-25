# Koin end-to-end test report

- **Date:** 25 December 2026
- **Device:** `kanakku` Android emulator, app data cleared first
- **Build:** release build installed at 00:35 (matches commit `cc41772` by time; not rebuilt for this run)

## Fix status

Fixed in the working tree on 25 December 2026: bugs 1 to 16. Not yet re-tested on the emulator; the results below describe the build as tested.

- **5:** the date picker no longer allows a new future date. Entries already dated in the future, or imported from a file, are unchanged.
- **9 to 11, 7:** the app now asks before saving instead of blocking.
- **17:** not changed. The number keyboard has no `e` and pasting `1e5` whole is rejected; only simulated key presses produce `15`.

## Bugs

### Critical: wrong money

| # | Bug | Steps | Result | Expected |
|---|---|---|---|---|
| 1 | CSV round trip turns a credit card into a bank | Card named "Visa", export CSV, clear data, import | Visa is a bank account, no cards, "Bank" drops from ₹10 750 to ₹8 649.50, card limit and bill days are lost | Same accounts and types |
| 2 | Import puts entries on the wrong account | Have a card and a cash account both named "Cash", import a CSV with account "Cash" | Rows go to the card | Match the right account, or ask |
| 3 | Huge imported amounts are accepted and overflow | Import a CSV row with amount `1e15` | Insights shows "-84%", Budgets shows "-2815578024564% used", the December bar disappears | Reject the row |
| 4 | Impossible dates are silently changed | Import a row dated `2026-13-45` | Saved as 14 February 2027 | Reject the row |

### High

| # | Bug | Steps | Result | Expected |
|---|---|---|---|---|
| 5 | Future spends count as spent but not in the balance | Add a spend dated 31 December on 25 December | Included in "you spent" and budgets, not in the bank balance | Treat it the same everywhere |
| 6 | Two accounts can have the same name | Add a card called "Cash" | Two identical "Cash" choices in Transfer and Bills | Reject duplicate names |
| 7 | A bill can be paid again and again | Tap Pay now three times on one monthly bill | Three payments dated today, due date jumps to 1 March | Warn when the next due date is far off |
| 8 | Zero amounts are imported | Import a row with amount `0` | An empty entry and a new category | Skip or reject |

### Medium

| # | Bug | Steps | Result |
|---|---|---|---|
| 9 | Spending more than you have gives no warning | Transfer ₹100 from Cash holding ₹0 | Cash shows -₹100 |
| 10 | Going over a card limit gives no warning | Card limit ₹100, amount spent ₹5 000 | Accepted, "-₹4 900 available" |
| 11 | Card bill can exceed what is owed | Set amount ₹999 999 999 on a card owing ₹5 000 | Accepted and shown as due |
| 12 | "Enter a name" stays after a name is typed | Save an empty bank form, then type a name | Error remains until the next Save |

### Low: display

| # | Bug |
|---|---|
| 13 | At 2x text size, budget names shrink to "M..." when amounts are large |
| 14 | Very large totals wrap onto two lines on Home, and the card tile shrinks its text until it is hard to read |
| 15 | In landscape, Home and New entry show very little above the bottom bar and Save button |
| 16 | Tapping a bill tile on Home opens the bill list, not that bill |
| 17 | Sending `1e5` key by key to an amount field leaves `15` (the `e` is dropped silently) |

## Test cases

| Area | Case | Result |
|---|---|---|
| Onboarding | Fresh start through setup | Pass |
| Onboarding | Finish setup, only default Cash | Pass |
| Accounts | Empty name | Pass |
| Accounts | Name of spaces only | Pass |
| Accounts | 45-character name | Pass (truncated) |
| Accounts | Balance over 9 digits | Pass (capped) |
| Accounts | Bill day 0 and 32 | Pass |
| Accounts | Bill day and due day 31 | Pass |
| Accounts | Card spent above limit | Fail (#10) |
| Accounts | Duplicate name | Fail (#6) |
| Accounts | Delete account that has entries | Pass (blocked) |
| Entry | Empty amount, `0` | Pass |
| Entry | `1.999` | Pass (limited to 2 decimals) |
| Entry | `-50` | Pass (not saved) |
| Entry | `1e5` | Fail (#17) |
| Entry | Largest amount, 999 999 999 | Pass |
| Entry | Future date | Fail (#5) |
| Entry | Triple-tap Save | Pass (one entry) |
| Entry | Note starting with `=` | Pass (escaped in CSV) |
| Transfer | Bank and cash balances | Pass |
| Transfer | From an empty account | Fail (#9) |
| Categories | Add new | Pass |
| Categories | Duplicate name, different case | Pass (blocked) |
| Categories | Name with `/` | Pass (blocked) |
| Bills | Empty form | Pass |
| Bills | Past due date shows Overdue | Pass |
| Bills | Pay moves due date one month | Pass |
| Bills | Pay repeatedly | Fail (#7) |
| Card | Set a due amount | Fail (#11) |
| Card | Pay prefills the due amount | Pass |
| Activity | Day, Week, Month, All, earlier and later | Pass |
| Activity | Week crossing into the new year | Pass |
| Search | By note, by category, no match | Pass |
| Budgets | Far over budget | Pass |
| Import | Junk CSV | Pass (clear message) |
| Import | Broken backup file | Pass (clear message) |
| Import | Bad date, zero, huge amount | Fail (#2, #3, #4, #8) |
| Export | JSON backup, clear, restore | Pass (identical) |
| Export | CSV, clear, import | Fail (#1) |
| Theme | Switch to Midnight, icon changes | Pass |
| Device | 2x text size | Partial (#13) |
| Device | Rotate while typing | Pass (input kept) |
| Device | App killed while typing | Draft lost, saved data kept |
| Stress | About 4 000 random taps and swipes | Pass (no crash or ANR) |

## Not tested

Physical phone, iOS, Year view in Activity, Week, Year and All in Insights, creating or editing budgets, editing or deleting an entry, subcategories, renaming or deleting a category, deleting a bill, Kosh import, a real TrackWallet export, TalkBack, and upgrading from an older version.

## Second round

Run on 25 December 2026 on `kanakku`, starting from a clean install, with fixes made as bugs were found. Two read-only code reviews ran alongside.

### Found and fixed

| Bug | Checked by |
|---|---|
| After a theme change, export and import closed their own file picker | Emulator |
| CSV import showed a false overdue card bill | Build only |
| Paying a bill gave no overdraw warning | Build only |
| A card payment on the bill day did not reduce a confirmed bill | Temporary logic test, emulator |
| Deleting a category or subcategory widened budgets | Temporary logic test, emulator |
| CSV import dropped transfer notes | Temporary logic test |
| Importing a CSV and then a backup doubled entries | Temporary logic test, emulator |
| CSV import never asked for the Cash balance when Cash was unused | Code only |
| Restoring a backup overwrote newer edits without asking | Emulator |
| A backup with "wallet-backup" in a note could not be restored | Code only |
| Long balances were cut off on Accounts | Emulator |
| Welcome screen could overflow on small screens | Normal size only |
| Silent failure on a subcategory name with `/` or a duplicate | Emulator |
| Tapping the selected Spend or Income tab cleared the category | Emulator |
| "Make default" discarded unsaved edits | Code only |
| Wrong reason when an account could not be deleted | Code only |

### Passed

Onboarding, adding banks and cards, spend, income, transfer, edit, delete, Activity and Insights ranges, search, budgets, bills, CSV and backup export and import, a real TrackWallet export, 2x text, landscape, and 10 000 random events with no crash.

### Still open

- The release build is signed with the debug key. A build from another machine could not update it without uninstalling, which deletes the data.
- Not tested: physical phone, iOS, Kosh import, TalkBack, a small screen.
