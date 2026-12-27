# Koin

[![CI](https://github.com/itsrahulap/koin/actions/workflows/ci.yml/badge.svg)](https://github.com/itsrahulap/koin/actions/workflows/ci.yml)
[![Licence: MIT](https://img.shields.io/badge/licence-MIT-blue.svg)](LICENSE)

A personal money tracker for Android, built with Flutter. Add a spend in two taps and see where the month went. Data stays on the phone, and amounts are in rupees.

<table>
<tr><td align="center" valign="top"><img src="docs/screens/01-welcome.png" width="220" alt="Welcome"><br><sub>Welcome</sub></td><td align="center" valign="top"><img src="docs/screens/05-banks-and-cards.png" width="220" alt="Banks and cards"><br><sub>Banks and cards</sub></td><td align="center" valign="top"><img src="docs/screens/10-add-spend.png" width="220" alt="Add spend"><br><sub>Add spend</sub></td><td align="center" valign="top"><img src="docs/screens/07-card-page.png" width="220" alt="Card page"><br><sub>Card page</sub></td></tr>
<tr><td align="center" valign="top"><img src="docs/screens/08-edit-bank.png" width="220" alt="Edit bank"><br><sub>Edit bank</sub></td><td align="center" valign="top"><img src="docs/screens/22-bills.png" width="220" alt="Bills"><br><sub>Bills</sub></td><td align="center" valign="top"><img src="docs/screens/16-category-detail.png" width="220" alt="Category detail"><br><sub>Category detail</sub></td><td align="center" valign="top"><img src="docs/screens/25-theme.png" width="220" alt="Theme"><br><sub>Theme</sub></td></tr>
</table>

[See every screen](docs/screens.md)

## Install

Download the APK for your phone from the [releases page](https://github.com/itsrahulap/koin/releases). Most phones need the `arm64-v8a` file. If there is no release yet, build it yourself as described below.

## Features

- **Accounts:** banks, cash and credit cards, with card limits, bill day and due day.
- **Entries:** spends, income and transfers, with categories, subcategories and notes, once or repeating.
- **Activity:** day, week, month, year and all-time views, with a spending chart, filters and search.
- **Insights:** where the money went, by category and by month.
- **Budgets:** weekly, monthly, yearly or one-time limits on the categories and accounts you choose.
- **Bills:** due dates and one-tap payment.
- **Themes:** Pine, Mint, Mono, Sky, Midnight and Dark. The launcher icon follows the theme.

## Run it

You need Flutter 3.50.1 or later, JDK 17 and an Android device or emulator.

```sh
flutter pub get
flutter run
```

Build a release APK:

```sh
flutter build apk --release --split-per-abi
```

Without `android/key.properties`, the release build is signed with the debug key. An APK built on a different computer then cannot update an installed copy, and uninstalling erases your data. See [Releasing](docs/releasing.md).

## Your data

Everything is stored in a local SQLite database (`koin.db`). Uninstalling the app deletes it.

- **Private:** the release build asks for no internet permission. There are no accounts, ads or analytics.
- **Back up:** Settings > Export backup saves a JSON file. Settings > Export spreadsheet saves a CSV. Backups are not encrypted.
- **Erase:** Settings > Erase all data removes everything on the phone.
- **Restore or import:** Settings > Import data accepts a Koin backup, a `wallet-backup` JSON file, or a CSV with the columns `Date, Transaction, Account, Amount_INR, Category, Subcategory, Note`.

## Project layout

| Path | Contents |
|---|---|
| `lib/models.dart` | Accounts, entries, bills, budgets and default categories |
| `lib/store.dart` | State and SQLite storage, backup and import |
| `lib/ledger.dart`, `lib/period.dart` | Balances, card billing, budget windows and date ranges |
| `lib/ui.dart` | Themes and shared widgets |
| `lib/screens/` | One file per screen |
| `lib/import_csv.dart`, `lib/import_kosh.dart` | Importers |
| `android/` | Launcher icons and the backup save dialog |
| `tool/` | Screenshot and logo generators |

## Development

```sh
flutter analyze
flutter test
flutter test tool/screens_test.dart   # refresh docs/screens
```

## Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md) and the [code of conduct](CODE_OF_CONDUCT.md). Report security problems as described in [SECURITY.md](SECURITY.md).

## Licence

[MIT](LICENSE)
